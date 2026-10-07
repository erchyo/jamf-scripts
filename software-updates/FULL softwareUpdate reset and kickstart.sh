#!/bin/bash


/usr/bin/defaults delete /Library/Preferences/com.apple.SoftwareUpdate.plist
rm /Library/Preferences/com.apple.SoftwareUpdate.plist
sleep 1
/bin/launchctl kickstart -k system/com.apple.softwareupdated; sleep 1