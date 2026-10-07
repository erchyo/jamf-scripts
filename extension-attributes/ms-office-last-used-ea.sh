#!/bin/bash

# Microsoft Office apps to check
officeApps=(
  "/Applications/Microsoft Word.app"
  "/Applications/Microsoft Excel.app"
  "/Applications/Microsoft PowerPoint.app"
  "/Applications/Microsoft Outlook.app"
  "/Applications/Microsoft OneNote.app"
)

latestEpoch=""
latestFormatted=""
anyInstalled="no"

for app in "${officeApps[@]}"; do
    if [ -d "$app" ]; then
        anyInstalled="yes"

        # Get last-used date from Spotlight metadata
        rawDate=$(mdls -name kMDItemLastUsedDate -raw "$app" 2>/dev/null)

        # Skip if never launched / no metadata
        if [[ -z "$rawDate" || "$rawDate" == "(null)" ]]; then
            continue
        fi

        # Convert to epoch + Jamf-friendly date format: YYYY-MM-DD HH:MM:SS
        epoch=$(date -jf "%Y-%m-%d %H:%M:%S %z" "$rawDate" "+%s" 2>/dev/null)
        formatted=$(date -jf "%Y-%m-%d %H:%M:%S %z" "$rawDate" "+%F %T" 2>/dev/null)

        # Skip if conversion failed
        if [[ -z "$epoch" || -z "$formatted" ]]; then
            continue
        fi

        # Keep the most recent date
        if [[ -z "$latestEpoch" || "$epoch" -gt "$latestEpoch" ]]; then
            latestEpoch="$epoch"
            latestFormatted="$formatted"
        fi
    fi
done

# Return result to Jamf
if [ -n "$latestFormatted" ]; then
    # Office installed and used at least once
    echo "<result>$latestFormatted</result>"
else
    if [ "$anyInstalled" = "yes" ]; then
        # Office installed but never launched (since metadata existed)
        echo "<result>Never</result>"
    else
        # No Office apps found
        echo "<result>Not Present</result>"
    fi
fi

exit 0