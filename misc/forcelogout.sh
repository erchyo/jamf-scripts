#!/bin/bash

message="Your new laptop needs to finish a few items, to do so it needs to log out."

windowType=utility 
title="Please log out"
iconPath="/Applications/IT Self Service.app/Contents/Resources/AppIcon.icns"
MSG=$(echo "$message")


HELPER=`"/Library/Application Support/JAMF/bin/jamfHelper.app/Contents/MacOS/jamfhelper" -windowType "$windowType" -title "$title" -description "$MSG"  -icon "$iconPath" -button1 Logout Now” -button2 Cancel -defaultButton 1 -cancelButton "2" -countdown "$timeout" -timeout "$timeout"`

echo "jamf helper result was $HELPER"

if [ "$HELPER" == "0" ]; then
	## Applescript to log out.
	osascript -e 'tell application "System Events" to log out'
	
	exit 0
else
	echo "user chose No";   
	exit 1
fi
