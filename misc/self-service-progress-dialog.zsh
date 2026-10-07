#!/bin/zsh
# shellcheck disable=SC2001
#set -x

####################################################################################################
#
# Self Service Policy Progress with swiftDialog
#
# Based on Bart Reardon's jss-progress.sh
# https://github.com/bartreardon/swiftDialog-scripts/blob/main/JamfSelfService/jss-progress.sh
#
# Shows a branded mini progress dialog in the bottom-right corner while a
# Jamf Pro policy runs via Self Service. Reads jamf.log in real time and
# surfaces each step to the user. Displays an error dialog if the policy fails.
#
# JAMF PARAMETERS
#   $4 - Policy display name (shown in dialog title)
#   $5 - Policy event trigger (used to call jamf policy -event)
#   $6 - Icon path (optional; falls back to Self Service app icon)
#   $7 - Log file path (optional; default: /var/tmp/jamfprogress.log)
#
# USAGE
#   Add this script to a Jamf Pro policy. Set the four parameters above.
#   The policy should NOT have a payload of its own — it calls $5 as a
#   separate trigger so the progress dialog can monitor jamf.log.
#
####################################################################################################

# ── Configuration ────────────────────────────────────────────────────────────

dialogBinary="/usr/local/bin/dialog"
jamf_log="/var/log/jamf.log"
dialog_log=$(mktemp -u /var/tmp/dialog.XXX)

# Branding
icon="/Library/Application Support/MyCompany/Images/MyCompanyIcon.png"
bannerImage="/Library/Application Support/MyCompany/Images/BrandNewBlue.jpg"
titleFont="name=SF Compact,colour=#EA9927,weight=light,size=28"
overlayIcon="SF=gearshape.fill,weight=semibold,colour1=#EA9927,colour2=#d4831f"
supportURL="https://mycompany.atlassian.net/servicedesk/customer/portal/2"

# ── Parameters ────────────────────────────────────────────────────────────────

policyName="${4}"                                   # e.g. "Install Microsoft Office"
policyTrigger="${5}"                                # e.g. "install-office"
customIcon="${6}"                                   # optional custom icon
scriptLog="${7:-"/var/tmp/jamfprogress.log"}"       # log file path

jamfPID=""
count=0

# ── Validate parameters ───────────────────────────────────────────────────────

if [[ -z "$policyName" ]] || [[ -z "$policyTrigger" ]]; then
    echo "ERROR: policyName (\$4) and policyTrigger (\$5) are required."
    exit 1
fi

# Use custom icon if provided, otherwise fall back to Self Service icon
if [[ -n "$customIcon" ]]; then
    icon="$customIcon"
elif [[ ! -f "$icon" ]]; then
    icon=$(defaults read /Library/Preferences/com.jamfsoftware.jamf.plist self_service_app_path 2>/dev/null)
fi

# ── Logging ───────────────────────────────────────────────────────────────────

function updatelog() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') | ${1}" >> "$scriptLog"
}

# ── Dialog helpers ────────────────────────────────────────────────────────────

function dialogcmd() {
    echo "${1}" >> "${dialog_log}"
    sleep 0.1
}

function launchDialog() {
    updatelog "Launching progress dialog for: ${policyName}"
    "$dialogBinary" \
        --mini \
        --moveable \
        --position bottomright \
        --title "${policyName}" \
        --titlefont "${titleFont}" \
        --icon "${icon}" \
        --overlayicon "${overlayIcon}" \
        --message "Please wait while **${policyName}** is being installed …" \
        --progress \
        --progresstext "Starting …" \
        --commandfile "${dialog_log}" \
        &
    updatelog "Dialog launched (PID: $!)"
}

function dialogError() {
    updatelog "Launching error dialog"
    "$dialogBinary" \
        --ontop \
        --moveable \
        --title "Installation Error — MyCompany IT" \
        --titlefont "${titleFont}" \
        --icon "${icon}" \
        --overlayicon caution \
        --bannerimage "${bannerImage}" \
        --message "### Something went wrong\n\nAn error occurred while installing **${policyName}**. Please contact IT support and include the following detail:\n\n\`${1}\`" \
        --button1text "Open IT Support" \
        --button1action "${supportURL}" \
        --button2text "Close" \
        &
    updatelog "Error dialog launched (PID: $!)"
}

# ── Core logic ────────────────────────────────────────────────────────────────

function quitScript() {
    updatelog "Quitting"
    dialogcmd "quit:"
    sleep 1
    killall tail 2>/dev/null
    [[ -e "${dialog_log}" ]] && rm "${dialog_log}"
    exit 0
}

function runPolicy() {
    updatelog "Triggering policy: ${policyTrigger}"
    jamf policy -event "${policyTrigger}" &
}

function getPolicyPID() {
    local datestamp
    datestamp=$(date "+%a %b %d %H:%M")
    updatelog "Waiting for jamf.log entry matching trigger: ${policyTrigger}"
    while [[ -z "${jamfPID}" ]]; do
        jamfPID=$(grep "${datestamp}" "${jamf_log}" \
            | grep "Checking for policies triggered by \"${policyTrigger}\"" \
            | tail -n1 \
            | awk -F"[][]" '{print $2}')
        sleep 0.1
    done
    updatelog "Jamf policy PID: ${jamfPID}"
}

function readJAMFLog() {
    updatelog "Tailing jamf.log for PID ${jamfPID}"
    while read -r line; do
        statusline=$(echo "${line}" | grep "${jamfPID}")
        case "${statusline}" in
            *"Script result: "*|"") continue ;;
            *Success*)
                updatelog "Policy succeeded"
                dialogcmd "progresstext: Complete ✓"
                dialogcmd "progress: complete"
                sleep 1.5
                quitScript
                ;;
            *failed*|*Failed*|*Error*)
                updatelog "Policy failed: ${statusline}"
                dialogcmd "progresstext: Failed"
                dialogcmd "progress: complete"
                sleep 1
                dialogcmd "quit:"
                dialogError "${statusline}"
                quitScript
                ;;
            *)
                progresstext=$(echo "${statusline}" | awk -F "]: " '{print $NF}')
                if [[ -n "${progresstext}" ]]; then
                    updatelog "Progress: ${progresstext}"
                    dialogcmd "progresstext: ${progresstext}"
                    dialogcmd "progress: increment"
                fi
                ;;
        esac
        ((count++))
        # Safety valve — exit after 50 log lines to prevent runaway
        if [[ ${count} -gt 50 ]]; then
            updatelog "Safety limit reached (${count} lines)"
            dialogcmd "progress: complete"
            sleep 0.5
            quitScript
        fi
    done < <(tail -f -n1 "${jamf_log}")
}

function main() {
    updatelog "***** Self Service Progress Dialog — Start *****"
    updatelog "Policy: ${policyName} | Trigger: ${policyTrigger}"
    launchDialog
    runPolicy
    sleep 1
    getPolicyPID
    readJAMFLog
    updatelog "***** Self Service Progress Dialog — End *****"
    quitScript
}

main
exit 0
