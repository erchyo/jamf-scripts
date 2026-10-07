#!/bin/bash

set -x

loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
echo "console user is $loggedInUser"

echo "Removing existing Avaya items"
pkill -f Avaya

folders=(
	"/Applications/Avaya Agent For Desktop.app"
	"/Users/$loggedInUser/Library/Preferences/avaya-agent/"

)
search="*"

for i in "${folders[@]}"
do
	echo "removing folder ${i}"
	rm -rf "${i}"
done

echo "Installing new copy of Avaya Agent for Desktop"

jamf policy -event avaya_agent_for_desktop

echo "Creating new Avaya directory for $loggedInUser"
mkdir /Users/$loggedInUser/Library/Preferences/avaya-agent/

echo "Moving config.xml to $loggedInUser Avaya preferences directory" 
cp -R -f /Library/Application\ Support/MyCompany/Avaya/config.xml /Users/$loggedInUser/Library/Preferences/avaya-agent/config.xml
echo "Fixing permissions for the new Avaya items"
chown -R $loggedInUser /Users/$loggedInUser/Library/Preferences/avaya-agent/
chmod -R 777 /Users/$loggedInUser/Library/Preferences/avaya-agent

exit 0