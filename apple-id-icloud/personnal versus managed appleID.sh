#!/bin/bash

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Personnal versus managed AppleID
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

domainsToCheck=("mycompany.com" "mycompany.co.uk" "gmail.com")
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
# If no user is logged-in; fail back to last logged-in user
if [[ -z "${loggedInUser}" || "${loggedInUser}" == "loginwindow" ]]; then
	loggedInUser=$( last -1 -t ttys000 | awk '{print $1}' )
fi

icloudaccount=$( defaults read /Users/"$loggedInUser"/Library/Preferences/MobileMeAccounts.plist Accounts | grep AccountID | cut -d '"' -f 2)
if [[ "$icloudaccount" =~ ".*@appleid\.mycompany\.com" ]]; then
	echo "<result>MAID</result>"
elif [[ "$icloudaccount" ]]; then
	echo "<result>Personal</result>"
else
	echo "<result>Not logged on</result>"
fi

exit -0