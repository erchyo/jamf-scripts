#!/bin/bash

set -x

message="Your laptop needs to log out to run a script to correct the system name and update inventory."


jamfHelper="/Library/Application Support/JAMF/bin/jamfHelper.app/Contents/MacOS/jamfHelper"
iconPath="/Applications/IT Self Service.app/Contents/Resources/AppIcon.icns"
MSG=$(echo "$message")
title="Please log out"

response= "$jamfHelper" -windowType hud \
-description "$MSG" \
-icon "$iconPath" \
-title "$title" \
-button1 "Continue" 
#-button2 "Cancel" \
#-defaultButton 1
#-cancelButton 2
