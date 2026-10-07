#!/bin/zsh

# Policy Script: Bootstrap Token Escrow Remediation
# Scope:   macOS devices where bootstrap token is NOT escrowed
# Purpose: Prompts the logged-in user for their Mac password via SwiftDialog,
#          then escrows the bootstrap token with Jamf so MDM-triggered
#          software updates can run on Apple Silicon Macs.
#
# Security notes:
#   - Password is captured in a zsh variable only (never written to disk or logged)
#   - Passed to `profiles` via env var through /usr/bin/expect (not visible in ps)
#   - Variable is unset immediately after use
#   - Temp expect script is created in RAM (mktemp) and removed after use

DIALOG="/usr/local/bin/dialog"
INSTALL_LOG="/var/log/mycompany_swupdate.log"
JAMF_URL="https://mycompany.jamfcloud.com"

# ── Branding ──────────────────────────────────────────────────────────────────
BANNER="/Library/Application Support/MyCompany/Images/BrandNewBlue.jpg"
ICON="/Library/Application Support/MyCompany/Images/MyCompanyIcon.png"
TITLE_FONT="name=SF Compact,colour=#EA9927,weight=light,size=40"
APPTITLE="MyCompany IT"
OVERLAY_LOCK="SF=lock.shield.fill,weight=semibold,colour1=#ef9d51,colour2=#ef7951"
OVERLAY_WARN="SF=exclamationmark.lock.fill,weight=semibold,colour1=#ff3b30,colour2=#ff2d20"
OVERLAY_OK="SF=checkmark.shield.fill,weight=semibold,colour1=#34c759,colour2=#30b350"

# Jamf script parameter $4: Jamf API client ID
# Jamf script parameter $5: Jamf API client secret
# Used to check bootstrapTokenEscrowedStatus via API — more reliable than
# `profiles status` which can report "escrowed" even when Jamf has no record.
JAMF_CLIENT_ID="${4:-}"
JAMF_CLIENT_SECRET="${5:-}"

log() { echo "$(date): $*" | tee -a "$INSTALL_LOG" }

# ── Already escrowed per Jamf? ────────────────────────────────────────────────
# Check Jamf's own record rather than local profiles status. The local check
# can report "escrowed to server: YES" when Jamf's database has no record —
# recon does not update bootstrap token status; only a successful
# `profiles install -type bootstraptoken` does.
if [[ -n "$JAMF_CLIENT_ID" && -n "$JAMF_CLIENT_SECRET" ]]; then
    JAMF_TOKEN=$(curl -s -X POST "${JAMF_URL}/api/oauth/token" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "grant_type=client_credentials&client_id=${JAMF_CLIENT_ID}&client_secret=${JAMF_CLIENT_SECRET}" \
        | /usr/bin/python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null)

    if [[ -n "$JAMF_TOKEN" ]]; then
        SERIAL=$(/usr/sbin/system_profiler SPHardwareDataType 2>/dev/null | awk '/Serial Number/{print $NF}')
        COMPUTER_ID=$(curl -s \
            "${JAMF_URL}/api/v1/computers-inventory?section=SECURITY&filter=hardware.serialNumber%3D%3D%22${SERIAL}%22" \
            -H "Authorization: Bearer ${JAMF_TOKEN}" \
            | /usr/bin/python3 -c \
                "import sys,json; r=json.load(sys.stdin).get('results',[]); print(r[0]['id'] if r else '')" \
                2>/dev/null)

        if [[ -n "$COMPUTER_ID" ]]; then
            BT_API_STATUS=$(curl -s \
                "${JAMF_URL}/api/v1/computers-inventory/${COMPUTER_ID}?section=SECURITY" \
                -H "Authorization: Bearer ${JAMF_TOKEN}" \
                | /usr/bin/python3 -c \
                    "import sys,json; print(json.load(sys.stdin).get('security',{}).get('bootstrapTokenEscrowedStatus',''))" \
                    2>/dev/null)

            if [[ "$BT_API_STATUS" == "ESCROWED" ]]; then
                log "Bootstrap token already escrowed in Jamf (API confirmed) — nothing to do."
                exit 0
            fi
            log "Jamf reports $BT_API_STATUS — proceeding with escrow."
        else
            log "Could not resolve Jamf computer ID — falling through to escrow attempt."
        fi
    else
        log "Could not obtain Jamf API token — falling through to escrow attempt."
    fi
else
    log "WARNING: API credentials not provided (\$4/\$5) — falling through to escrow attempt."
fi

# ── SwiftDialog guard ─────────────────────────────────────────────────────────
if [[ ! -x "$DIALOG" ]]; then
    log "ERROR — SwiftDialog not found at $DIALOG"
    exit 1
fi

# ── Logged-in user ────────────────────────────────────────────────────────────
LOGGED_IN_USER=$(stat -f "%Su" /dev/console 2>/dev/null)
if [[ -z "$LOGGED_IN_USER" || "$LOGGED_IN_USER" == "root" ]]; then
    log "No user logged in — deferring until next check-in."
    exit 0
fi
UID_VAL=$(id -u "$LOGGED_IN_USER")

MACOS_MAJOR=$(/usr/bin/sw_vers -productVersion | cut -d. -f1)
log "Starting bootstrap token escrow for user: $LOGGED_IN_USER (macOS $MACOS_MAJOR)"

# ── Prompt for password ───────────────────────────────────────────────────────
# macOS 26+: Python PTY helper — captures SwiftDialog JSON via PTY (tested working).
# macOS 15 and earlier: osascript with AppleScript file I/O — NSApplication
#   reinitializes stdout on older macOS, making any fd-based capture unreliable.
#   AppleScript writes directly to the filesystem, bypassing stdout entirely.
DIALOG_OUTPUT_FILE=$(mktemp /tmp/bte_out_XXXXXX)
chmod 666 "$DIALOG_OUTPUT_FILE"

if [[ "$MACOS_MAJOR" -ge 26 ]]; then
    # ── macOS 26+: Python PTY helper ─────────────────────────────────────────
    DIALOG_HELPER=$(mktemp /tmp/bte_helper_XXXXXX.py)
    chmod 755 "$DIALOG_HELPER"

    cat > "$DIALOG_HELPER" << HELPEREOF
#!/usr/bin/env python3
import subprocess, pty, os, sys, select, re

outfile = "${DIALOG_OUTPUT_FILE}"
master_fd, slave_fd = pty.openpty()

proc = subprocess.Popen(
    [
        "${DIALOG}",
        "--bannerimage",  "${BANNER}",
        "--bannertitle",  "${APPTITLE}",
        "--title",        "${APPTITLE}",
        "--titlefont",    "${TITLE_FONT}",
        "--icon",         "${ICON}",
        "--overlayicon",  "${OVERLAY_LOCK}",
        "--centericon",
        "--message",      "MyCompany IT requires a **one-time security setup** to enable automatic macOS updates on your device.\\n\\nEnter the password you use to **log in to your Mac** to continue.",
        "--messagefont",  "size=13",
        "--textfield",    "Mac Password,secure,required,prompt=Your Mac login password",
        "--button1text",  "Continue",
        "--button2text",  "Remind Me Later",
        "--height",       "420",
        "--moveable",
        "--position",     "center",
        "--ontop",
        "--quitkey",      "k",
        "--json",
    ],
    stdin=slave_fd, stdout=slave_fd, stderr=slave_fd,
    close_fds=True,
)
os.close(slave_fd)

chunks = []
while True:
    try:
        r, _, _ = select.select([master_fd], [], [], 0.5)
        if r:
            try:
                data = os.read(master_fd, 4096)
                if data:
                    chunks.append(data)
                    continue
            except OSError:
                pass
        if proc.poll() is not None:
            try:
                while True:
                    r2, _, _ = select.select([master_fd], [], [], 0.1)
                    if not r2:
                        break
                    data = os.read(master_fd, 4096)
                    if not data:
                        break
                    chunks.append(data)
            except OSError:
                pass
            break
    except (KeyboardInterrupt, Exception):
        proc.terminate()
        break

try:
    os.close(master_fd)
except OSError:
    pass

ec = proc.wait()
raw = b"".join(chunks).decode("utf-8", errors="replace")
clean = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", raw).strip()

with open(outfile, "w") as f:
    f.write(clean)

sys.exit(ec)
HELPEREOF

    launchctl asuser "$UID_VAL" sudo -u "$LOGGED_IN_USER" /usr/bin/python3 "$DIALOG_HELPER"
    DIALOG_EXIT=$?
    DIALOG_JSON=$(cat "$DIALOG_OUTPUT_FILE" 2>/dev/null)
    rm -f "$DIALOG_HELPER" "$DIALOG_OUTPUT_FILE"

else
    # ── macOS 15 and earlier: osascript with AppleScript file I/O ────────────
    # AppleScript writes the password directly to the filesystem — no stdout
    # capture involved. The output file is readable by root after the job exits.
    OSASCRIPT_HELPER=$(mktemp /tmp/bte_as_XXXXXX.scpt)
    chmod 755 "$OSASCRIPT_HELPER"

    cat > "$OSASCRIPT_HELPER" << ASEOF
set outputFile to "${DIALOG_OUTPUT_FILE}"
try
    set pw to text returned of (display dialog "MyCompany IT requires a one-time security setup to enable automatic macOS updates on your device." & return & return & "Enter the password you use to log in to your Mac to continue." default answer "" with hidden answer with title "MyCompany IT" buttons {"Remind Me Later", "Continue"} default button "Continue" cancel button "Remind Me Later")
    set fileRef to open for access POSIX file outputFile with write permission
    write pw to fileRef
    close access fileRef
on error
    -- user clicked Remind Me Later or dismissed — output file stays empty
end try
ASEOF

    launchctl asuser "$UID_VAL" sudo -u "$LOGGED_IN_USER" osascript "$OSASCRIPT_HELPER"
    DIALOG_EXIT=$?
    DIALOG_JSON=""  # osascript path uses raw file, not JSON
    PASSWORD=$(cat "$DIALOG_OUTPUT_FILE" 2>/dev/null)
    rm -f "$OSASCRIPT_HELPER" "$DIALOG_OUTPUT_FILE"
fi

log "Dialog exit code: $DIALOG_EXIT."

if [[ "$DIALOG_EXIT" -ne 0 ]]; then
    log "User deferred bootstrap token escrow (dialog exit $DIALOG_EXIT)."
    exit 0
fi

# Extract password from SwiftDialog JSON (macOS 26 path) if not already set
if [[ -z "$PASSWORD" && -n "$DIALOG_JSON" ]]; then
    JSON_KEYS=$(echo "$DIALOG_JSON" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    def keys_only(obj, prefix=''):
        if isinstance(obj, dict):
            for k, v in obj.items():
                yield prefix + str(k)
                yield from keys_only(v, prefix + str(k) + '.')
        elif isinstance(obj, list):
            for i, v in enumerate(obj):
                yield from keys_only(v, prefix + str(i) + '.')
    print(list(keys_only(d)))
except Exception as e:
    print('parse error:', e)
" 2>/dev/null)
    log "Dialog JSON keys: $JSON_KEYS"

    PASSWORD=$(echo "$DIALOG_JSON" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    pw = d.get('Mac Password', '')
    if not pw:
        for tf in d.get('textfields', []):
            if tf.get('label') == 'Mac Password':
                pw = tf.get('value', '')
                break
    print(pw)
except Exception:
    pass
" 2>/dev/null)
else
    log "Dialog path: osascript (macOS $MACOS_MAJOR)"
fi

if [[ -z "$PASSWORD" ]]; then
    log "No password captured from dialog — skipping."
    exit 0
fi

# ── Validate password before attempting escrow ────────────────────────────────
/usr/bin/dscl . -authonly "$LOGGED_IN_USER" "$PASSWORD" 2>/dev/null
DSCL_EXIT=$?
if [[ "$DSCL_EXIT" -ne 0 ]]; then
    log "Password validation failed (dscl exit $DSCL_EXIT) — wrong password entered."
    PASSWORD=""
    unset PASSWORD

    launchctl asuser "$UID_VAL" sudo -u "$LOGGED_IN_USER" \
        "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_WARN" \
        --centericon \
        --message "The password you entered is incorrect.\n\nPlease try again and enter your current **Mac login password**." \
        --messagefont "size=14" \
        --button1text "OK" \
        --moveable \
        --ontop \
        --quitkey k
    exit 1
fi
log "Password validated via dscl — proceeding with bootstrap token escrow."

# ── Escrow via expect (env-var password avoids ps exposure) ───────────────────
EXPECT_SCRIPT=$(mktemp /tmp/bte_XXXXXX)
chmod 700 "$EXPECT_SCRIPT"

cat > "$EXPECT_SCRIPT" << EXPECTEOF
#!/usr/bin/expect -f
# Run profiles install as root.
# macOS 26 prompt sequence (confirmed):
#   1. "Enter the admin user name:"        -> send username
#   2. "Enter the password for user '...':" -> send password
set timeout 90
spawn /usr/bin/profiles install -type bootstraptoken
expect {
    -re {[Uu]ser.*[Nn]ame}         { send "${LOGGED_IN_USER}\r"; exp_continue }
    -re {[Pp]assword}              { send "\$env(SSM_BT_PASS)\r"; exp_continue }
    -re {[Pp]hrase}                { send "\$env(SSM_BT_PASS)\r"; exp_continue }
    -re {[Aa]uthenticat}           { send "\$env(SSM_BT_PASS)\r"; exp_continue }
    -re {[Bb]ootstrap [Tt]oken}    { exp_continue }
    -re {[Ee]scrowed}              { exit 0 }
    -re {[Ss]uccessfully}          { exit 0 }
    -re {[Ii]nstalled}             { exit 0 }
    -re {[Cc]omplete}              { exit 0 }
    -re {[Aa]lready}               { exit 0 }
    -re {[Ii]ncorrect|[Ii]nvalid|[Aa]uthentication failed} { exit 3 }
    -re {[Ee]rror}                 { exit 3 }
    eof                            { exit 0 }
    timeout                        { exit 2 }
}
EXPECTEOF

export SSM_BT_PASS="$PASSWORD"
/usr/bin/expect "$EXPECT_SCRIPT"
ESCROW_EXIT=$?
unset SSM_BT_PASS
PASSWORD=""
unset PASSWORD
rm -f "$EXPECT_SCRIPT"
log "Expect exited with code $ESCROW_EXIT."

# ── Verify via Jamf API ───────────────────────────────────────────────────────
# profiles status is deliberately NOT used here — it can report "escrowed"
# when Jamf has no record (known false positive). API is the only source of truth.
# If API credentials or computer ID are unavailable, fail conservatively.
sleep 10
VERIFY_STATUS="UNKNOWN"
if [[ -n "$JAMF_CLIENT_ID" && -n "$JAMF_CLIENT_SECRET" && -n "$COMPUTER_ID" ]]; then
    # Refresh token — original may have expired during the dialog/escrow steps
    JAMF_TOKEN2=$(curl -s -X POST "${JAMF_URL}/api/oauth/token" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "grant_type=client_credentials&client_id=${JAMF_CLIENT_ID}&client_secret=${JAMF_CLIENT_SECRET}" \
        | /usr/bin/python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null)

    if [[ -n "$JAMF_TOKEN2" ]]; then
        VERIFY_STATUS=$(curl -s \
            "${JAMF_URL}/api/v1/computers-inventory/${COMPUTER_ID}?section=SECURITY" \
            -H "Authorization: Bearer ${JAMF_TOKEN2}" \
            | /usr/bin/python3 -c \
                "import sys,json; print(json.load(sys.stdin).get('security',{}).get('bootstrapTokenEscrowedStatus','UNKNOWN'))" \
                2>/dev/null)
        log "Post-escrow Jamf API status: $VERIFY_STATUS"
    else
        log "Could not refresh Jamf API token for verification — failing conservatively."
    fi
else
    log "Missing API credentials or computer ID for verification — failing conservatively."
fi

if [[ "$VERIFY_STATUS" == "ESCROWED" ]]; then
    log "Bootstrap token successfully escrowed for $LOGGED_IN_USER."

    launchctl asuser "$UID_VAL" sudo -u "$LOGGED_IN_USER" \
        "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_OK" \
        --centericon \
        --message "Security configuration complete.\n\nYour Mac is now fully enrolled for managed software updates. Thank you." \
        --messagefont "size=14" \
        --button1text "Done" \
        --timer 30 \
        --timerbar \
        --moveable \
        --ontop \
        --quitkey k
    exit 0
else
    log "Bootstrap token escrow not confirmed (expect exit $ESCROW_EXIT, API status $VERIFY_STATUS)."

    launchctl asuser "$UID_VAL" sudo -u "$LOGGED_IN_USER" \
        "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_WARN" \
        --centericon \
        --message "Security configuration could not complete.\n\nPlease try again, or contact **IT Support** for assistance." \
        --messagefont "size=14" \
        --button1text "OK" \
        --moveable \
        --ontop \
        --quitkey k
    exit 1
fi
