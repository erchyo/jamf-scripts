#!/bin/bash

loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
mkdir /Users/$loggedInUser/Library/Preferences/avaya-agent/
chmod 777 /Users/$loggedInUser/Library/Preferences/avaya-agent/
cp -R -f /Library/Application\ Support/MyCompany/Avaya/config.xml /Users/$loggedInUser/Library/Preferences/avaya-agent/config.xml
