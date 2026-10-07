#!/bin/zsh

dockutilbin=$(/usr/bin/which dockutil)
loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
loggedInUserPlist="/Users/$loggedInUser/Library/Preferences/com.apple.dock.plist"

$dockutilbin --remove all --no-restart $loggedInUserPlist; sleep 2
$dockutilbin --add file:///Applications/Google\ Chrome.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Avaya\ Agent\ For\ Desktop.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Rapid\ Wrapper.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Rapid\ Wrapper\ Primary.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Rapid\ Wrapper\ Secondary.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Utilities/Audio\ MIDI\ Setup.app/ --no-restart $loggedInUserPlist
##$dockutilbin --add file:///System/Applications/System\ Preferences.app/ --no-restart $loggedInUserPlist
##$dockutilbin --add '/Applications/' --view grid --display folder --sort name --no-restart $loggedInUserPlist
##$dockutilbin --add '~/Downloads/' --view fan --display folder --sort name $loggedInUserPlist

exit 0
