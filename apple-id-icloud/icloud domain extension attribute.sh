#!/bin/zsh
loggedInUser=$(stat -f%Su /dev/console)
icloudaccount=$( defaults read /Users/"$loggedInUser"/Library/Preferences/MobileMeAccounts.plist Accounts | grep AccountID | cut -d '"' -f 2)
if [[ "$icloudaccount" =~ ".*@appleid\.mycompany\.com" ]]; then
    echo "<result>MAID</result>"
elif [[ "$icloudaccount" ]]; then
    echo "<result>Personal</result>"
else
    echo "<result>Not logged on</result>"
fi

mobiledocuments=$( defaults read /Users/"$loggedInUser"/Library/Preferences/MobileMeAccounts.plist Accounts | grep MOBILE_DOCUMENTS | cut -d '"' -f 2)
if [[ "MOBILE_DOCUMENTS" =~ "1" ]]; then
    echo "<result>enabled</result>"
else
    echo "<result>Not logged on</result>"
fi

exit -0