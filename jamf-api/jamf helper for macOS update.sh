#!/bin/bash

#set -x
#
#message="Good day from MyCompany IT. 
#
#The newest operating system version is now available for upgrade. Please plan to upgrade to macOS 12 in the near future.
#The process should take at least 45 minutes to complete and will require a restart.
#
#Be sure to take a moment before starting to backup any critical items to Google drive.
#
#If you have any questions please open a HelpDesk ticket"
#
#
#jamfHelper="/Library/Application Support/JAMF/bin/jamfHelper.app/Contents/MacOS/jamfHelper"
#iconPath="/Applications/Self Service.app/Contents/Resources/AppIcon.icns"
#MSG=$(echo "$message")
#title="macOS update available"
#
#response= "$jamfHelper" -windowType utility \
#-description "$MSG" \
#-icon "$iconPath" \
#-title "$title" \
#-button1 "Thank you" \
#-button2 "Cancel" \
#-button3 "test" \
#-defaultButton 1 \
#-cancelButton 2


#jamfselfservice://content?entity=app&id=1&action=view


jamf_helper="/Library/Application Support/JAMF/bin/jamfHelper.app/Contents/MacOS/jamfHelper"

app="$4"
title="${app} Upgrade"
msg="There is an upgrade available for ${app}. Click "Install" to open the Self Service policy to view the upgrade."
icon="/System/Library/PreferencePanes/SoftwareUpdate.prefPane/Contents/Resources/SoftwareUpdate.icns"

current_user=$(/bin/echo "show State:/Users/ConsoleUser" | /usr/sbin/scutil | /usr/bin/awk '/Name :/&&!/loginwindow/{print $3}')
current_uid=$(id -u "$current_user")

policy_id="$5"
action="$6"

url="jamfselfservice://content?entity=app&id=1&action=view"

user_response=$("$jamf_helper" 
	-windowType utility 
	-title "$title" 
	-description "$msg" 
	-icon "$icon" 
	-button1 "Install" 
	-button2 "Now Now" 
	-defaultButton 1)

if [ "$user_response" == "0" ]; then
	/bin/launchctl asuser $current_uid open $url
else
	exit 0
fi