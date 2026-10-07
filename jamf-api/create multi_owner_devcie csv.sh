#!/usr/bin/env bash
# ⚠️  CREDENTIAL WARNING
# This script contained hardcoded credentials that have been replaced with placeholders.
# Before using: set YOUR_CLIENT_ID_HERE, YOUR_CLIENT_SECRET_HERE, and/or YOUR_PASSWORD_HERE
# to real values via environment variables or a secrets manager — never hardcode them.

set -euo pipefail

# ====== CONFIG ======
JAMF_URL="https://mycompany.jamfcloud.com"
CLIENT_ID="YOUR_CLIENT_ID_HERE"
CLIENT_SECRET="YOUR_CLIENT_SECRET_HERE"PAGE_SIZE=2000
OUT_DIR="$HOME/Desktop"
OUT_DEVICES_CSV="$OUT_DIR/multi_owner_devices.csv"          # <-- EA script uses this
OUT_USERS_CSV="$OUT_DIR/users_with_multiple_computers.csv"  # summary
REFRESH_SECONDS=600
# Optional: ignore service/shared accounts (regex, case-insensitive)
IGNORE_REGEX='^(mycompanyadmin|admin|shared|loaner|lab|test)\b'
# ====================

need(){ command -v "$1" >/dev/null || { echo "Missing $1"; exit 1; }; }
need jq
mkdir -p "$OUT_DIR"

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

get_page() {
  local page="$1" resp code body
  resp=$(curl -sS -w '\n%{http_code}' \
    -H "Authorization: Bearer $TOKEN" \
    "$JAMF_URL/api/v1/computers-inventory?section=USER_AND_LOCATION&section=GENERAL&section=HARDWARE&page-size=$PAGE_SIZE&page=$page")
  code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
  if [[ "$code" == "401" ]]; then
    refresh_token
    resp=$(curl -sS -w '\n%{http_code}' \
      -H "Authorization: Bearer $TOKEN" \
      "$JAMF_URL/api/v1/computers-inventory?section=USER_AND_LOCATION&section=GENERAL&section=HARDWARE&page-size=$PAGE_SIZE&page=$page")
    code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
  fi
  [[ "$code" == "200" ]] || { echo "Inventory fetch failed (HTTP $code)"; echo "$body"; exit 1; }
  printf '%s' "$body"
}

tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
: > "$tmp"

refresh_token
last_refresh=$(date +%s)
page=0
while :; do
  now=$(date +%s); if (( now - last_refresh > REFRESH_SECONDS )); then refresh_token; last_refresh=$now; fi

  body="$(get_page "$page")"
  count="$(jq '.results | length' <<<"$body")"
  [[ "$count" -eq 0 ]] && break

  # Build rows: norm_key, username, email, computer_id, serial, name
  jq -r '
    .results[]
    | {
        username: (.userAndLocation.username // ""),
        email: (.userAndLocation.email // ""),
        id: .id,
        serial: .hardware.serialNumber,
        name: .general.name
      }
    | select((.username != "" or .email != ""))
    | .norm = ( (if .email != "" then .email else .username end) | ascii_downcase | gsub("^\\s+|\\s+$"; "") )
    | [ .norm, .username, .email, .id, .serial, .name ] | @csv
  ' <<<"$body" >> "$tmp"

  page=$((page+1))
done

# ----- Write the two CSVs -----

# 1) Users with counts >1
echo "username,device_count" > "$OUT_USERS_CSV"
awk -F, -v IGN="$IGNORE_REGEX" '
  BEGIN{IGNORECASE=1}
  { norm=$1; gsub(/(^"|"$)/,"",norm); if (norm ~ IGN) next; c[norm]++ }
  END{ for (k in c) if (c[k]>1) print k "," c[k] }
' "$tmp" | sort -t, -k2,2nr >> "$OUT_USERS_CSV"

# 2) Devices for only those multi-device users (EA script input)
echo "username,computer_id,serial_number,computer_name" > "$OUT_DEVICES_CSV"
awk -F, -v IGN="$IGNORE_REGEX" '
  BEGIN{IGNORECASE=1}
  { rows[NR]=$0; n=NR; norm=$1; gsub(/(^"|"$)/,"",norm); if (norm !~ IGN) keys[NR]=norm; }
  END{
    for (i=1;i<=n;i++){ if(keys[i]!="") cnt[keys[i]]++ }
    for (i=1;i<=n;i++){
      if(keys[i]!="" && cnt[keys[i]]>1){
        split(rows[i],f,",")
        norm=f[1]; u=f[2]; e=f[3]; id=f[4]; sn=f[5]; name=f[6]
        gsub(/(^"|"$)/,"",u); gsub(/(^"|"$)/,"",e);
        gsub(/(^"|"$)/,"",id); gsub(/(^"|"$)/,"",sn); gsub(/(^"|"$)/,"",name);
        if (u=="") u=norm
        print u "," id "," sn "," name
      }
    }
  }
' "$tmp" >> "$OUT_DEVICES_CSV"

echo "Wrote:"
echo " - $OUT_USERS_CSV"
echo " - $OUT_DEVICES_CSV"