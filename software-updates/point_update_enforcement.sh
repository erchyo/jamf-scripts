#!/bin/zsh

# Policy Script: macOS Point Update Enforcement
# Scope: macOS 26.x devices
# Deploy as: Jamf policy — recommended schedule: every 2 hours, or at minimum
#   once in the morning AND once at 18:00 ET so Day 7 enforcement fires on time.
#
# Behavior:
#   Days 1–6 + Day 7 before 18:00 ET : dismissible SwiftDialog reminder
#   Day 7 at 18:00 ET (or overdue)    : blocking 60-min countdown → install → restart
#   Minor updates (26.x.y)            : dismissible informational notification
#
# Plist: /Library/Preferences/com.mycompany.swupdates.plist
# Keys written by the EA are mirrored here for self-healing (policy can run
# before the EA inventory cycle stamps the plist).

PLIST="/Library/Preferences/com.mycompany.swupdates.plist"
DIALOG="/usr/local/bin/dialog"
DEFAULTS=/usr/bin/defaults
CURRENT_DATE=$(date +%Y-%m-%d)
DIALOG_CMD_FILE="/var/tmp/com.mycompany.swupdate_dialog_cmd"
INSTALL_LOG="/var/log/mycompany_swupdate.log"
SW_ICON="/System/Library/CoreServices/Software Update.app"

# Jamf script parameter $4: operating mode
#   (empty) → reminder mode: show dismissible dialogs Days 1–6 + Day 7 pre-18:00
#   enforce → enforcement mode: skip reminders; only run the Day 7 18:00+ blocking flow
MODE="${4:-remind}"

# Jamf script parameter $5: Jamf Pro API client ID
# Jamf script parameter $6: Jamf Pro API client secret
# Used by enforcement block to trigger MDM update plan (bypasses softwareupdate
# auth requirement on macOS 26 for devices without bootstrap token escrowed).
JAMF_URL="https://mycompany.jamfcloud.com"
JAMF_CLIENT_ID="${5:-}"
JAMF_CLIENT_SECRET="${6:-}"

# ── OS guard ──────────────────────────────────────────────────────────────────
OS_MAJOR=$(sw_vers -productVersion | cut -d'.' -f1)
if [[ "$OS_MAJOR" != "26" ]]; then
    exit 0
fi

# ── SwiftDialog guard ─────────────────────────────────────────────────────────
if [[ ! -x "$DIALOG" ]]; then
    echo "ERROR: SwiftDialog not found at $DIALOG" >&2
    exit 1
fi

# ── Logged-in user ────────────────────────────────────────────────────────────
LOGGED_IN_USER=$(stat -f "%Su" /dev/console 2>/dev/null)

run_dialog() {
    if [[ -z "$LOGGED_IN_USER" || "$LOGGED_IN_USER" == "root" ]]; then
        return 0  # no user session; skip dialog but continue script logic
    fi
    local uid
    uid=$(id -u "$LOGGED_IN_USER")
    launchctl asuser "$uid" sudo -u "$LOGGED_IN_USER" "$DIALOG" "$@"
}

# ── Detect pending updates ────────────────────────────────────────────────────
SWU_OUTPUT=$(softwareupdate -l 2>/dev/null)

POINT_UPDATE_VERSION=""
POINT_UPDATE_TITLE=""
MINOR_UPDATE_VERSION=""
MINOR_UPDATE_TITLE=""

SWU_REGEX='Title: (macOS[^,]+), Version: ([0-9]+\.[0-9]+(\.[0-9]+)?)[, ]'

while IFS= read -r line; do
    if [[ "$line" =~ $SWU_REGEX ]]; then
        RAW_VERSION="$match[2]"
        PATCH_SEGMENT="$match[3]"
        VERSION_MAJOR=$(echo "$RAW_VERSION" | cut -d'.' -f1)

        if [[ "$VERSION_MAJOR" == "26" ]]; then
            if [[ -z "$PATCH_SEGMENT" ]]; then
                POINT_UPDATE_VERSION="$RAW_VERSION"
                POINT_UPDATE_TITLE="$match[1]"
            else
                MINOR_UPDATE_VERSION="$RAW_VERSION"
                MINOR_UPDATE_TITLE="$match[1]"
            fi
        fi
    fi
done <<< "$SWU_OUTPUT"

# ── Minor update: informational only (no enforcement) ────────────────────────
if [[ -n "$MINOR_UPDATE_VERSION" ]]; then
    run_dialog \
        --title "macOS Update Available" \
        --message "**$MINOR_UPDATE_TITLE** is available.\n\nInstall at your convenience via **System Settings → General → Software Update**." \
        --button1text "OK" \
        --icon "$SW_ICON" \
        --small \
        --moveable \
        --quitkey k
fi

# ── No point update — clean stale plist keys and exit ────────────────────────
if [[ -z "$POINT_UPDATE_VERSION" ]]; then
    $DEFAULTS delete "$PLIST" PointUpdateVersion        2>/dev/null
    $DEFAULTS delete "$PLIST" PointUpdateTitle          2>/dev/null
    $DEFAULTS delete "$PLIST" PointUpdateFirstDetected  2>/dev/null
    exit 0
fi

# ── Plist sync (mirrors EA; self-heals if EA hasn't run yet) ─────────────────
STORED_VERSION=$($DEFAULTS read "$PLIST" PointUpdateVersion       2>/dev/null)
STORED_DATE=$($DEFAULTS read "$PLIST"    PointUpdateFirstDetected 2>/dev/null)

if [[ "$STORED_VERSION" == "$POINT_UPDATE_VERSION" && -n "$STORED_DATE" ]]; then
    FIRST_DETECTED="$STORED_DATE"
else
    FIRST_DETECTED="$CURRENT_DATE"
    $DEFAULTS write "$PLIST" PointUpdateVersion       -string "$POINT_UPDATE_VERSION"
    $DEFAULTS write "$PLIST" PointUpdateTitle         -string "$POINT_UPDATE_TITLE"
    $DEFAULTS write "$PLIST" PointUpdateFirstDetected -string "$FIRST_DETECTED"
fi

# ── Deadline calculation ──────────────────────────────────────────────────────
# Day 1 = FIRST_DETECTED; enforcement = Day 8 (DAYS_ELAPSED >= 7).
# No time-of-day check — purely day-count based so enforcement is timezone-agnostic.
DEADLINE_DATE=$(date -j -v+7d -f "%Y-%m-%d" "$FIRST_DETECTED" +%Y-%m-%d)
DEADLINE_DISPLAY=$(date -j -f "%Y-%m-%d" "$DEADLINE_DATE" "+%A, %B %-d")

TODAY_EPOCH=$(date -j -f "%Y-%m-%d" "$CURRENT_DATE" +%s)
FIRST_EPOCH=$(date -j -f "%Y-%m-%d" "$FIRST_DETECTED" +%s)
DAYS_ELAPSED=$(( (TODAY_EPOCH - FIRST_EPOCH) / 86400 ))

# ── Days 1–7: dismissible reminder ───────────────────────────────────────────
# Enforcement policy ($4=enforce) skips this block entirely.
if [[ "$MODE" != "enforce" ]] && [[ "$DAYS_ELAPSED" -lt 7 ]]; then

    if [[ "$DAYS_ELAPSED" -ge 6 ]]; then
        # Day 7 — heightened urgency (enforcement fires tomorrow)
        URGENCY="**This update will be enforced tomorrow. Please install today to avoid interruption.**\n\n"
    elif [[ "$DAYS_ELAPSED" -ge 5 ]]; then
        # Day 6 — early urgency warning
        URGENCY="**This update must be installed within the next 2 days.**\n\n"
    else
        URGENCY=""
    fi

    run_dialog \
        --title "macOS Update Required" \
        --message "${URGENCY}**$POINT_UPDATE_TITLE** must be installed by **$DEADLINE_DISPLAY**.\n\nAfter that deadline your Mac will update automatically. Please install at a convenient time to avoid interruption.\n\n**System Settings → General → Software Update**" \
        --button1text "Install Now" \
        --button2text "Dismiss" \
        --icon "$SW_ICON" \
        --moveable \
        --quitkey k
    DIALOG_EXIT=$?

    # button1 (exit 0) → open Software Update; anything else → dismissed
    if [[ "$DIALOG_EXIT" -eq 0 ]]; then
        open "x-apple.systempreferences:com.apple.Software-Update-Settings.extension"
    fi
    exit 0
fi

# ── Day 8+ (DAYS_ELAPSED >= 7): blocking enforcement ─────────────────────────
# Timezone-agnostic — enforcement fires when 7 full days have elapsed regardless
# of the device's local timezone or time of day.
if [[ "$DAYS_ELAPSED" -lt 7 ]]; then
    exit 0
fi

echo "$(date): Enforcement triggered for $POINT_UPDATE_TITLE (elapsed days: $DAYS_ELAPSED)" | tee -a "$INSTALL_LOG"

# Step 1 — 60-minute countdown; user saves work before install begins
run_dialog \
    --title "macOS Update Installing Soon" \
    --message "**$POINT_UPDATE_TITLE** will install automatically when the timer reaches zero.\n\nPlease **save all open work now**. Your Mac will restart during installation." \
    --button1text "Install Now" \
    --timer 3600 \
    --timerbar \
    --ontop \
    --icon "$SW_ICON" \
    --iconsize 128 \
    --quitkey k
# Install proceeds regardless of how the dialog closed (button or timer)

# Step 2 — Trigger update via Jamf MDM managed software update plan
# Bypasses softwareupdate auth requirement on macOS 26 (no bootstrap token needed).
# The MDM command handles download, install, and restart autonomously.
echo "$(date): Triggering MDM software update plan via Jamf API" | tee -a "$INSTALL_LOG"

INSTALL_EXIT=1  # default to failure; set to 0 on success

if [[ -z "$JAMF_CLIENT_ID" || -z "$JAMF_CLIENT_SECRET" ]]; then
    echo "$(date): ERROR — API credentials not provided (params \$5/\$6 missing)" | tee -a "$INSTALL_LOG"
else
    # Get OAuth token
    JAMF_TOKEN=$(curl -s -X POST "${JAMF_URL}/api/oauth/token" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "grant_type=client_credentials&client_id=${JAMF_CLIENT_ID}&client_secret=${JAMF_CLIENT_SECRET}" \
        | /usr/bin/python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null)

    if [[ -z "$JAMF_TOKEN" ]]; then
        echo "$(date): ERROR — failed to obtain Jamf API token" | tee -a "$INSTALL_LOG"
    else
        # Resolve this device's Jamf computer ID via serial number
        SERIAL=$(/usr/sbin/system_profiler SPHardwareDataType 2>/dev/null | awk '/Serial Number/{print $NF}')
        COMPUTER_ID=$(curl -s \
            "${JAMF_URL}/api/v1/computers-inventory?section=GENERAL&filter=hardware.serialNumber%3D%3D%22${SERIAL}%22" \
            -H "Authorization: Bearer ${JAMF_TOKEN}" \
            | /usr/bin/python3 -c \
                "import sys,json; r=json.load(sys.stdin).get('results',[]); print(r[0]['id'] if r else '')" \
                2>/dev/null)

        if [[ -z "$COMPUTER_ID" ]]; then
            echo "$(date): ERROR — could not resolve Jamf computer ID for serial ${SERIAL}" | tee -a "$INSTALL_LOG"
        else
            echo "$(date): Posting update plan for computer ID ${COMPUTER_ID}" | tee -a "$INSTALL_LOG"
            MDM_HTTP=$(curl -s -o /dev/null -w "%{http_code}" \
                -X POST "${JAMF_URL}/api/v1/managed-software-updates/plans" \
                -H "Authorization: Bearer ${JAMF_TOKEN}" \
                -H "Content-Type: application/json" \
                -d "{
                    \"devices\": [{\"deviceId\": \"${COMPUTER_ID}\", \"objectType\": \"COMPUTER\"}],
                    \"config\": {
                        \"updateAction\": \"DOWNLOAD_INSTALL_RESTART\",
                        \"versionType\": \"LATEST_ANY\",
                        \"maxDeferrals\": 0
                    }
                }")
            echo "$(date): Jamf plans API returned HTTP ${MDM_HTTP}" | tee -a "$INSTALL_LOG"
            [[ "$MDM_HTTP" == "200" || "$MDM_HTTP" == "201" ]] && INSTALL_EXIT=0
        fi
    fi
fi

# Step 3 — Handle failure or confirm success
if [[ "$INSTALL_EXIT" -ne 0 ]]; then
    run_dialog \
        --title "Update Could Not Be Scheduled" \
        --message "**$POINT_UPDATE_TITLE** could not be scheduled automatically.\n\nPlease install manually via **System Settings → General → Software Update** or contact IT Support." \
        --button1text "Open Software Update" \
        --button2text "OK" \
        --icon caution \
        --moveable \
        --quitkey k
    DIALOG_EXIT=$?
    [[ "$DIALOG_EXIT" -eq 0 ]] && \
        open "x-apple.systempreferences:com.apple.Software-Update-Settings.extension"
    exit "$INSTALL_EXIT"
fi

# Step 4 — Confirm to user; MDM handles install and restart from here
run_dialog \
    --title "macOS Update Scheduled" \
    --message "**$POINT_UPDATE_TITLE** has been scheduled to install.\n\nYour Mac will download, install, and restart automatically. Please save any remaining open work." \
    --button1text "OK" \
    --icon "$SW_ICON" \
    --iconsize 128 \
    --moveable \
    --timer 60 \
    --timerbar \
    --quitkey k
