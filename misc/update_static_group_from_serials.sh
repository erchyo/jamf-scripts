#!/usr/bin/env bash
# ⚠️  CREDENTIAL WARNING
# This script contained hardcoded credentials that have been replaced with placeholders.
# Before using: set YOUR_CLIENT_ID_HERE, YOUR_CLIENT_SECRET_HERE, and/or YOUR_PASSWORD_HERE
# to real values via environment variables or a secrets manager — never hardcode them.

#
# update_static_group_from_serials.sh
#
# Read a list of serial numbers and replace the membership of a
# static Jamf Pro Computer Group with exactly those computers.
#
# Requirements:
#   - jq installed
#   - Jamf API client (client ID/secret) with:
#       * Jamf Pro API: Read Computers / Computer Inventory
#       * Classic API: Read / Update Computer Groups, Read Computers
#
# Config below; then run:
#   ./update_static_group_from_serials.sh
#

set -euo pipefail

# --- CONFIG ---

JAMF_URL="https://mycompany.jamfcloud.com"
CLIENT_ID="YOUR_CLIENT_ID_HERE"
CLIENT_SECRET="YOUR_CLIENT_SECRET_HERE"

# Name of the static group you want this script to manage
STATIC_GROUP_NAME="Office – reclaim candidates (60 days)"

# Path to the newline-separated serial list
SERIALS_FILE="$HOME/reclaim_serials.txt"

# --- sanity checks ---

: "${JAMF_URL:?JAMF_URL is empty}"
: "${CLIENT_ID:?CLIENT_ID is empty}"
: "${CLIENT_SECRET:?CLIENT_SECRET is empty}"
: "${STATIC_GROUP_NAME:?STATIC_GROUP_NAME is empty}"

if [[ ! -f "$SERIALS_FILE" ]]; then
  echo "ERROR: SERIALS_FILE not found: $SERIALS_FILE" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required but not installed." >&2
  exit 1
fi

# --- helper: get OAuth token ---

get_token() {
  local token_json
  token_json="$(
    curl -s -X POST \
      -H "Content-Type: application/x-www-form-urlencoded" \
      -d "grant_type=client_credentials&client_id=${CLIENT_ID}&client_secret=${CLIENT_SECRET}" \
      "${JAMF_URL}/api/oauth/token"
  )"
  echo "$token_json" | jq -r '.access_token // empty'
}

# Helpers to call Classic API with a fresh token each time (short-lived tokens)

jamf_get() {
  local path="$1"
  local token
  token="$(get_token)"
  if [[ -z "$token" ]]; then
    echo "ERROR: Failed to obtain token for GET $path" >&2
    exit 1
  fi
  curl -s \
    -H "Authorization: Bearer ${token}" \
    -H "Accept: application/json" \
    "${JAMF_URL}${path}"
}

jamf_put_xml() {
  local path="$1"
  local xml_body="$2"
  local token
  token="$(get_token)"
  if [[ -z "$token" ]]; then
    echo "ERROR: Failed to obtain token for PUT $path" >&2
    exit 1
  fi
  curl -s -X PUT \
    -H "Authorization: Bearer ${token}" \
    -H "Content-Type: text/xml" \
    -d "$xml_body" \
    "${JAMF_URL}${path}"
}

# --- find the static group by name ---

echo "Looking up static group: ${STATIC_GROUP_NAME}" >&2

GROUP_ENC="${STATIC_GROUP_NAME// /%20}"
GROUP_ENC="${GROUP_ENC//\(/%28}"
GROUP_ENC="${GROUP_ENC//\)/%29}"
GROUP_ENC="${GROUP_ENC//–/%E2%80%93}"  # handle en dash if present

GROUP_JSON="$(jamf_get "/JSSResource/computergroups/name/${GROUP_ENC}")"

GROUP_ID="$(echo "$GROUP_JSON" | jq -r '.computer_group.id // empty')"
GROUP_IS_SMART="$(echo "$GROUP_JSON" | jq -r '.computer_group.is_smart // false')"
GROUP_NAME_ACTUAL="$(echo "$GROUP_JSON" | jq -r '.computer_group.name // empty')"

if [[ -z "$GROUP_ID" ]]; then
  echo "ERROR: Could not find computer group named '${STATIC_GROUP_NAME}'." >&2
  exit 1
fi

if [[ "$GROUP_IS_SMART" == "true" ]]; then
  echo "ERROR: Group '${STATIC_GROUP_NAME}' is a SMART group, not static. Aborting." >&2
  exit 1
fi

echo "Found static group '${GROUP_NAME_ACTUAL}' (ID=${GROUP_ID})" >&2

# --- build list of <computer><id>...</id></computer> elements ---

COMPUTERS_XML=""

# Deduplicate serials and ignore blanks/comments
echo "Resolving serials to computer IDs from: $SERIALS_FILE" >&2
while IFS= read -r SERIAL; do
  SERIAL="${SERIAL%%[[:space:]]*}"
  SERIAL="${SERIAL//$'\r'/}"
  [[ -z "$SERIAL" ]] && continue
  [[ "$SERIAL" =~ ^# ]] && continue

  echo "  Looking up serial: ${SERIAL}" >&2

  COMP_JSON="$(jamf_get "/JSSResource/computers/serialnumber/${SERIAL}")"

  COMP_ID="$(echo "$COMP_JSON" | jq -r '.computer.id // empty')"
  COMP_NAME="$(echo "$COMP_JSON" | jq -r '.computer.general.name // empty')"

  if [[ -z "$COMP_ID" || "$COMP_ID" == "null" ]]; then
    echo "    WARNING: No computer found with serial '${SERIAL}' – skipping" >&2
    continue
  fi

  echo "    Found computer ID=${COMP_ID}, name='${COMP_NAME}'" >&2

  COMPUTERS_XML+="      <computer><id>${COMP_ID}</id></computer>\n"

done < <(sort -u "$SERIALS_FILE")

if [[ -z "$COMPUTERS_XML" ]]; then
  echo "WARNING: No valid computers resolved from serial list. Group will be emptied." >&2
fi

# --- build XML payload to REPLACE group membership ---

XML_PAYLOAD="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<computer_group>
  <id>${GROUP_ID}</id>
  <name>${GROUP_NAME_ACTUAL}</name>
  <is_smart>false</is_smart>
  <computers>
${COMPUTERS_XML}  </computers>
</computer_group>
"

echo "Updating static group '${GROUP_NAME_ACTUAL}' (ID=${GROUP_ID}) with new membership..." >&2

UPDATE_RESPONSE="$(jamf_put_xml "/JSSResource/computergroups/id/${GROUP_ID}" "$XML_PAYLOAD")"

echo "Update response:" >&2
echo "$UPDATE_RESPONSE" >&2

echo "Done. Static group '${GROUP_NAME_ACTUAL}' should now contain the computers from ${SERIALS_FILE}."