#!/bin/bash

# Running checkSetupDone function to determine if the rest of this script needs to run.
# Yes, if $HOME/Library/Preferences/com.mycompanyimc.docksetup.plist file does not exist.
# Otherwise, assume this setup script has already run for this user and does not
# need to run again.

set -x

#We need to wait for the dock to actually start
until [[ $(pgrep Dock) ]]; do
    wait
done

checkSetupDone()    {

    if [ -f $HOME/Library/Preferences/com.mycompanyimc.docksetup.plist ] ; then
        echo "Dock setup already ran exiting"
        exit 0
    fi

}


loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
loggedInUserPlist="/Users/$loggedInUser/Library/Preferences/com.apple.dock.plist"


configureDefaultDock()  {

    DOCKUTIL=/usr/local/bin/dockutil

    $DOCKUTIL --remove all --no-restart $loggedInUserPlist

    $DOCKUTIL --add '/Applications/Google Chrome.app' --no-restart $loggedInUserPlist

    $DOCKUTIL --add '/Applications/Avaya Agent For Desktop.app' --no-restart $loggedInUserPlist
    
    $DOCKUTIL --add '/Applications/Rapid Wrapper Primary.app' --no-restart $loggedInUserPlist
    
    $DOCKUTIL --add '/Applications/Rapid Wrapper Secondary.app' --no-restart $loggedInUserPlist
    
    $DOCKUTIL --add '/Applications/UKG Ready.app' --no-restart $loggedInUserPlist
    
    $DOCKUTIL --add '/System/Applications/System Preferences.app' --no-restart $loggedInUserPlist
    
    $DOCKUTIL --add '/System/Applications/Utilities/Audio MIDI Setup.app' $loggedInUserPlist
    
    touch $HOME/Library/Preferences/com.mycompanyimc.docksetup.plist

}

checkSetupDone
configureDefaultDock


exit 0


dockutilbin=$(/usr/bin/which dockutil)
loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
loggedInUserPlist="/Users/$loggedInUser/Library/Preferences/com.apple.dock.plist"


$dockutilbin --remove all --no-restart $loggedInUserPlist; sleep 2
$dockutilbin --add file:///Applications/Google\ Chrome.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Avaya\ Agent\ For\ Desktop.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Rapid\ Wrapper\ Primary.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/Rapid\ Wrapper\ Secondary.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///Applications/UKG\ Ready.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///System/Applications/System\ Preferences.app/ --no-restart $loggedInUserPlist
$dockutilbin --add file:///System/Applications/Utilities/Audio\ MIDI\ Setup.app/ $loggedInUserPlist