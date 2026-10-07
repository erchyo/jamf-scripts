#!/bin/bash
set -x

# Define managed domains
managedDomains=("mycompany.com")

# Set PATH
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

# Get the logged-in user
loggedInUser=$(stat -f%Su /dev/console)

# Retrieve iCloud Account ID
icloudaccount=$(defaults read "/Users/$loggedInUser/Library/Preferences/MobileMeAccounts.plist" Accounts 2>/dev/null | grep AccountID | cut -d '"' -f 2 | tr -d '[:space:]')

# Debugging: Uncomment this to verify extracted email
# echo "Extracted iCloud Account: $icloudaccount"

# Check if we found an iCloud account
if [[ -n "$icloudaccount" ]]; then
    # Loop through managed domains and check if the email ends with any of them
    for domain in "${managedDomains[@]}"; do
        if [[ "$icloudaccount" == *"@$domain" ]]; then
            echo "<result>MAID</result>"
            exit 0
        fi
    done
    echo "<result>Personal</result>"
else
    echo "<result>Not logged on</result>"
fi

exit 0