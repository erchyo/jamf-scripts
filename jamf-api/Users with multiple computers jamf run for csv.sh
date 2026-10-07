#!/usr/bin/env bash
# ⚠️  CREDENTIAL WARNING
# This script contained hardcoded credentials that have been replaced with placeholders.
# Before using: set YOUR_CLIENT_ID_HERE, YOUR_CLIENT_SECRET_HERE, and/or YOUR_PASSWORD_HERE
# to real values via environment variables or a secrets manager — never hardcode them.

set -euo pipefail

# ======= CONFIG =======
JAMF_URL="https://mycompany.jamfcloud.com"
CLIENT_ID="YOUR_CLIENT_ID_HERE"
CLIENT_SECRET="YOUR_CLIENT_SECRET_HERE"

EA_ID=61
EA_VALUE="Yes"
CSV="$HOME/Desktop/multi_owner_devices.csv"

# safety nets
REFRESH_SECONDS=600          # periodic re-auth
MAX_AUTH_RETRIES=5           # retries for /oauth/token
MAX_REQ_RETRIES=3            # retries for PATCH 5xx/429
# ======================

need() { command -v "$1" >/dev/null || { echo "Missing $1"; exit 1; }; }
need jq
[[ -f "$CSV" ]] || { echo "CSV not found: $CSV"; exit 1; }

# Ensure it's the right CSV shape
read -r __hdr < "$CSV" || true
__expected="username,computer_id,serial_number,computer_name"
if [[ "$__hdr" != "$__expected" ]]; then
  echo "CSV header mismatch."
  echo "  Got     : $__hdr"
  echo "  Expected: $__expected"
  echo "Point to multi_owner_devices.csv."
  exit 1
fi

# ---- OAuth with retry/backoff ----
TOKEN=""
refresh_token() {
  local attempt=1 resp code body
  while (( attempt <= MAX_AUTH_RETRIES )); do
    resp=$(curl -sS -m 45 -w '\n%{http_code}' -X POST "$JAMF_URL/api/v1/oauth/token" \
      -H "Content-Type: application/x-www-form-urlencoded" \
      --data-urlencode "client_id=$CLIENT_ID" \
      --data-urlencode "client_secret=$CLIENT_SECRET" \
      -d "grant_type=client_credentials")
    code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
    if [[ "$code" == "200" ]]; then
      TOKEN=$(jq -r '.access_token // empty' <<<"$body")
      [[ -n "$TOKEN" ]] || { echo "Auth succeeded but no token in body"; return 1; }
      return 0
    fi
    # retry on transient
    if [[ "$code" =~ ^(429|5[0-9][0-9])$ ]]; then
      sleep $(( 2 ** (attempt-1) ))
      ((attempt++))
      continue
    fi
    echo "Auth failed (HTTP $code): $body"
    return 1
  done
  echo "Auth failed after $MAX_AUTH_RETRIES attempts"
  return 1
}

# ---- PATCH one computer with retry/backoff ----
do_patch_once() {
  local id="$1" body="$2"
  curl -sS -m 45 -o /dev/null -w '%{http_code}' \
    -X PATCH "$JAMF_URL/api/v1/computers-inventory-detail/$id" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "$body"
}

do_patch() {
  # retries 5xx/429; on 401 it refreshes token and retries once immediately
  local id="$1" body="$2" code attempt=1
  while (( attempt <= MAX_REQ_RETRIES )); do
    code="$(do_patch_once "$id" "$body")"
    case "$code" in
      200) echo "$code"; return 0 ;;
      401)
        # token expired mid-run: refresh & one immediate retry (doesn't count toward backoff attempts)
        refresh_token || { echo "$code"; return 0; }
        code="$(do_patch_once "$id" "$body")"
        [[ "$code" == "200" ]] && { echo "$code"; return 0; }
        ;; # fall through to handle other codes
      429|5??)
        sleep $(( 2 ** (attempt-1) ))
        ((attempt++))
        continue
        ;;
    esac
    # non-retryable
    echo "$code"; return 0
  done
  echo "$code"
}

# initial token
refresh_token || exit 1
last_refresh=$(date +%s)

echo "Updating EA $EA_ID='$EA_VALUE' from $CSV"

# open CSV without a pipe so TOKEN updates persist
exec 3<"$CSV"
IFS=, read -r _h1 _h2 _h3 _h4 <&3 || true

while IFS=, read -r username computer_id serial_number computer_name <&3; do
  # periodic re-auth
  now=$(date +%s)
  if (( now - last_refresh > REFRESH_SECONDS )); then
    refresh_token || { echo "Auth failed during periodic refresh"; exit 1; }
    last_refresh=$now
  fi

  # clean fields
  computer_id=${computer_id//\"/}; computer_id=${computer_id%$'\r'}
  serial_number=${serial_number//\"/}; serial_number=${serial_number%$'\r'}
  [[ -n "$computer_id" ]] || continue

  # correct EA payload
  body=$(jq -nc --argjson did "$EA_ID" --arg v "$EA_VALUE" \
         '{extensionAttributes:[{definitionId:($did|tonumber), values:[$v]}]}')

  code="$(do_patch "$computer_id" "$body")"
  if [[ "$code" == "200" ]]; then
    echo "OK  : id=$computer_id serial=$serial_number"
  else
    # fetch error body for context
    err=$(curl -sS -m 45 -X PATCH "$JAMF_URL/api/v1/computers-inventory-detail/$computer_id" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Content-Type: application/json" \
      -d "$body")
    echo "FAIL: id=$computer_id serial=$serial_number → HTTP $code"
    echo "      $err"
  fi

  # optional gentle throttle
  # sleep 0.05
done

exec 3<&-