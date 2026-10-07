#!/bin/bash

loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
loggedInUserPlist="/Users/$loggedInUser/Library/Preferences/com.apple.dock.plist"

defaults write $loggedInUserPlist "show-recents" -bool "false"
defaults write $loggedInUserPlist "tilesize" -int 40
defaults write $loggedInUserPlist "magnification" -bool "false"

killall Dock

exit 0


#/Users/ericyoung/Library/Preferences/com.apple.dock.plist