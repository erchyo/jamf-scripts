#!/bin/bash

currentUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ { print $3 }' )

echo $currentUser

/usr/local/bin/jamf setcomputername -name $currentUser
/usr/local/jamf/bin/jamf recon -endUsername $currentUser

