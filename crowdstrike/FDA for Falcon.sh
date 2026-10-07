#!/bin/bash

# Read the CrowdStrike Full Disk Access status from MDMOverrides.plist
crowdStrikeStatus=$(sudo /usr/libexec/PlistBuddy -c "Print :CrowdStrike:kTCCServiceSystemPolicySysAdminFiles:Allowed" /Library/Application\ Support/com.apple.TCC/MDMOverrides.plist)

# Determine the Jamf Pro attribute value based on the CrowdStrike status
if [[ $crowdStrikeStatus == "1" ]]; then
    jamfAttribute="Allowed"
else
    jamfAttribute="Not Allowed"
fi

# Output the Jamf Pro attribute value
echo "<result>$jamfAttribute</result>"