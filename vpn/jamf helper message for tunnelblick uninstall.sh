#!/bin/bash

set -x

message="We are now using Global protect as the default VPN client. The old client, Tunnelblick, needs to be un-installed

Selecting Continue in this dialog will trigger the program that removes Tunnelblick

The process is automated, but take note that you may be asked to provide permission for access to resources on your system so that the program may access items to be removed.

					**Examples**
Tunnelblick Uninstaller wants access to control: Finder,System Events, and Contacts

If you have any questions or concerns, please feel free to contact: helpdesk@mycompany.com"


jamfHelper="/Library/Application Support/JAMF/bin/jamfHelper.app/Contents/MacOS/jamfHelper"
iconPath="/Applications/IT Self Service.app/Contents/Resources/AppIcon.icns"
MSG=$(echo "$message")
title="Tunnelblick VPN Client removal"

response= "$jamfHelper" -windowType utility \
-description "$MSG" \
-icon "$iconPath" \
-title "$title" \
-button1 "Continue" \
-button2 "Cancel" \
-button3 "test" \
-defaultButton 1 \
-cancelButton 2
