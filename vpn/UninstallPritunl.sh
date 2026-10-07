#!/bin/bash

rm -rf /Applications/Pritunl.app

sudo launchctl unload com.pritunl.service.plist
sudo launchctl remove com.pritunl.service.plist

rm -r ~/Library/Application\ Support/pritunl
rm ~/Library/Preferences/com.electron.pritunl.*
