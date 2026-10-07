#!/bin/zsh
#verify_ssid-EA.sh
RESULT="Unknown"
LAPTOP=$( system_profiler SPHardwareDataType | grep "Model Identifier" | grep "Book" )
if [[ -z "${LAPTOP}" ]]; then
RESULT="N/A"
else
SSID_INDEX=$( networksetup -listpreferredwirelessnetworks en0 | awk '/MyCompany Guest/{print NR-2}' )
if [[ -z "$SSID_INDEX" ]]; then
RESULT="Missing"
else
RESULT=${SSID_INDEX}
fi
fi
echo "<result>${RESULT}</result>"
exit 0