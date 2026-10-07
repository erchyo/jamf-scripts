#!/bin/bash

loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
loggedInUserPlist="/Users/$loggedInUser/Library/Preferences/com.apple.dock.plist"

rm -rf $loggedInUserPlist

killall Dock

wait 5 

defaults delete $loggedInUserPlist

killall Dock

exit 0



until [ -f $loggedInUserPlist ]
do
	sleep 5
done
echo "plist found"
