#!/bin/bash
set -x

#Determine the logged in user
loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
echo "console user is $loggedInUser"
#Determine logged in users Dock plist
loggedInUserPlist="/Users/$loggedInUser/Library/Preferences/com.apple.dock.plist"
# add the TRM shortcuts to the dock.
echo "Setting the Dock for the new TRM items"
dockutilbin=$(/usr/bin/which dockutil)
$dockutilbin --remove file:///Applications/Rapid\ Wrapper\ Primary.app/ --no-restart $loggedInUserPlist
$dockutilbin --remove file:///Applications/Rapid\ Wrapper\ Secondary.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/TRM\ -\ Monitoring\ Center\ Primary.app --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/TRM\ -\ Monitoring\ Center\ Secondary.app $loggedInUserPlist

exit -0 

# delete the old rapid wrapper shortcuts from the applications folder

rm -rf /Applications/Rapid\ Wrapper\ Primary.app/
rm -rf /Applications/Rapid\ Wrapper\ Secondary.app/

# the script IMC set Per User Per Computer items needs to be corrected in jamf as below

echo "Setting the Dock"
dockutilbin=$(/usr/bin/which dockutil)
$dockutilbin --remove file:///Applications/Rapid\ Wrapper\ Primary.app/ --no-restart $loggedInUserPlist
$dockutilbin --remove file:///Applications/Rapid\ Wrapper\ Secondary.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/TRM - Monitoring\ Center\ Primary.app --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/TRM - Monitoring\ Center\ Secondary.app --no-restart $loggedInUserPlist

