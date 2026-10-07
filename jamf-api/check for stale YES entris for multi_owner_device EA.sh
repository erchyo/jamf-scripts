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
EA_ON="Yes"
EA_OFF="No"
CSV="/Users/eric.young/Desktop/multi_owner_devices.csv"
PAGE_SIZE=2000
REFRESH_SECONDS=600
# ======================

need() { command -v "$1" >/dev/null || { echo "Missing $1"; exit 1; }; }
need jq
[[ -f "$CSV" ]] || { echo "CSV not found: $CSV"; exit 1; }

refresh_token() {
  local resp code
  resp=$(curl -sS -w '\n%{http_code}' -X POST "$JAMF_URL/api/v1/oauth/token" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "client_id=$CLIENT_ID" \
    --data-urlencode "client_secret=$CLIENT_SECRET" \
    -d "grant_type=client_credentials")
  code="${resp##*$'\n'}"
  [[ "$code" == "200" ]] || { echo "Auth failed (HTTP $code)"; exit 1; }
  TOKEN=$(jq -r '.access_token' <<< "${resp%$'\n'*}")
}

# PATCH EA for one computer id, return HTTP code
patch_ea() {
  local id="$1" val="$2" body
  body=$(jq -nc --argjson did "$EA_ID" --arg v "$val" \
         '{extensionAttributes:[{definitionId:($did|tonumber), values:[$v]}]}')
  curl -sS -o /dev/null -w '%{http_code}' \
    -X PATCH "$JAMF_URL/api/v1/computers-inventory-detail/$id" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "$body"
}

# GET one inventory page including EXTENSION_ATTRIBUTES
get_page() {
  local page="$1" resp code body
  resp=$(curl -sS -w '\n%{http_code}' \
    -H "Authorization: Bearer $TOKEN" \
    "$JAMF_URL/api/v1/computers-inventory?section=EXTENSION_ATTRIBUTES&page-size=$PAGE_SIZE&page=$page")
  code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
  if [[ "$code" == "401" ]]; then
    refresh_token
    resp=$(curl -sS -w '\n%{http_code}' \
      -H "Authorization: Bearer $TOKEN" \
      "$JAMF_URL/api/v1/computers-inventory?section=EXTENSION_ATTRIBUTES&page-size=$PAGE_SIZE&page=$page")
    code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
  fi
  [[ "$code" == "200" ]] || { echo "Inventory fetch failed (HTTP $code)"; echo "$body"; exit 1; }
  printf '%s' "$body"
}

refresh_token
last_refresh=$(date +%s)

# Desired IDs from CSV (column 2), de-quoted and deduped
DESIRED_IDS="$(mktemp)"; trap 'rm -f "$DESIRED_IDS"' EXIT
awk -F, 'NR>1 {gsub(/"/,"",$2); gsub(/\r/,"",$2); if($2!="") print $2}' "$CSV" \
  | sort -u > "$DESIRED_IDS"
desired_count=$(wc -l < "$DESIRED_IDS"); echo "Desired (from CSV): $desired_count devices"

# Current EA=Yes from Jamf (scan all pages)
CURRENT_YES="$(mktemp)"; trap 'rm -f "$CURRENT_YES"' EXIT
: > "$CURRENT_YES"

page=0
while :; do
  now=$(date +%s); if (( now - last_refresh > REFRESH_SECONDS )); then refresh_token; last_refresh=$now; fi
  body="$(get_page "$page")"
  count="$(jq '.results | length' <<<"$body")"
  [[ "$count" -eq 0 ]] && break

  # For each result, if any extensionAttribute matches (definitionId==EA_ID && values includes EA_ON), print id
  jq -r --argjson did "$EA_ID" --arg on "$EA_ON" '
    .results[]
    | select( any(.extensionAttributes[]?; (.definitionId == ($did|tonumber)) and (.values[]? == $on) ) )
    | .id' <<<"$body" >> "$CURRENT_YES"

  page=$((page+1))
done

sort -u -o "$CURRENT_YES" "$CURRENT_YES"
current_count=$(wc -l < "$CURRENT_YES"); echo "Currently EA='$EA_ON' in Jamf: $current_count devices"

# Extras = currently-Yes but NOT in desired CSV
EXTRAS="$(mktemp)"; trap 'rm -f "$EXTRAS"' RETURN
comm -23 "$CURRENT_YES" "$DESIRED_IDS" > "$EXTRAS"
extra_count=$(wc -l < "$EXTRAS"); echo "To clear (set EA='$EA_OFF'): $extra_count devices"

if (( extra_count == 0 )); then
  echo "Nothing to clear. Smart Group should match the CSV set."
  exit 0
fi

# Clear EA for extras
while read -r id; do
  [[ -n "$id" ]] || continue
  now=$(date +%s); if (( now - last_refresh > REFRESH_SECONDS )); then refresh_token; last_refresh=$now; fi
  code=$(patch_ea "$id" "$EA_OFF")
  if [[ "$code" == "401" ]]; then
    refresh_token; last_refresh=$(date +%s)
    code=$(patch_ea "$id" "$EA_OFF")
  fi
  if [[ "$code" == "200" ]]; then
    echo "OFF : id=$id"
  else
    echo "FAIL OFF id=$id → HTTP $code"
  fi
  # optional gentle throttle:
  # sleep 0.05
done < "$EXTRAS"

echo "Cleanup complete."