#!/bin/bash

loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
echo "console user is $loggedInUser"

#echo "creatign Avaya directory"
#mkdir /Users/$loggedInUser/Library/Preferences/avaya-agent/
#chmod 777 /Users/$loggedInUser/Library/Preferences/avaya-agent/

echo "Moving avaya-agent to $loggedInUser preferences directory" 
cp -R -f /Library/Application\ Support/MyCompany/Avaya/avaya-agent /Users/$loggedInUser/Library/Preferences/
chown -R $loggedInUser /Users/$loggedInUser/Library/Preferences/avaya-agent
chmod -R 777 /Users/$loggedInUser/Library/Preferences/avaya-agent