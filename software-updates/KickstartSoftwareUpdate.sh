#!/bin/bash

/usr/bin/defaults delete /Library/Preferences/com.apple.SoftwareUpdate.plist && /bin/rm -rf /Library/Preferences/com.apple.SoftwareUpdate.plist; /bin/launchctl kickstart -k system/com.apple.softwareupdated