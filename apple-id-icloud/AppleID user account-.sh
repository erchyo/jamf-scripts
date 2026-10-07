#!/bin/bash

export PATH=/usr/bin:/bin:/usr/sbin:/sbin

loggedInUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )
# If no user is logged-in; fail back to last logged-in user
if [[ -z "${loggedInUser}" || "${loggedInUser}" == "loginwindow" ]]; then
	loggedInUser=$( last -1 -t ttys000 | awk '{print $1}' )
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Retrieve all iCloud accounts
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
iCloudTest=$( defaults read /Users/"${loggedInUser}"/Library/Preferences/MobileMeAccounts.plist Accounts | grep AccountID | cut -d '"' -f 2)

echo "<result>$iCloudTest</result>"