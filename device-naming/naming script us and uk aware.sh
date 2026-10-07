#!/bin/bash

set -x

# Finding the serial number of current Apple computer
serialNumber=$(ioreg -c IOPlatformExpertDevice -d 2 | awk -F\" '/IOPlatformSerialNumber/{print $(NF-1)}')

echo "Serial Number: $serialNumber"

# Finding the currently logged in console user
currentUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ { print $3 }' )

echo "Current User: $currentUser"

# Define the domains
domain1="mycompany.com"
domain2="mycompany.co.uk"

# Initialize a variable to track if it's a UK user
isUKUser=false

# Setting the variable for the fully qualified Okta names with @domain1
oktauser1="$currentUser@$domain1"
echo "Attempting recon with: $oktauser1"

# Building the base variable for the computer name
realComputerNameBase="$currentUser-SSM-$serialNumber"

# Setting the computer name initially with the base name
jamf setComputerName -name "$realComputerNameBase"

# Running a recon against LDAP to lookup and assign the computer per the current user's full Okta name
jamf recon -endUsername "$oktauser1"

# Check the exit status of the previous command
if [ $? -ne 0 ]; then
    echo "Recon with $oktauser1 failed. Trying with $domain2..."
    # If the first recon fails, try with the second domain
    oktauser2="$currentUser@$domain2"
    echo "Attempting recon with: $oktauser2"
    jamf recon -endUsername "$oktauser2"
    if [ $? -ne 0 ]; then
        echo "Recon with $oktauser2 also failed. Please check the username or LDAP configuration."
        exit 1 # Exit with an error if both attempts fail
    else
        echo "Recon successful with $oktauser2."
        isUKUser=true # Set to true if UK domain was successful
    fi
else
    echo "Recon successful with $oktauser1."
fi

# Now, based on whether it's a UK user, update the computer name if necessary
if [ "$isUKUser" = true ]; then
    finalComputerName="${realComputerNameBase}-UK"
    echo "UK user detected. Updating computer name to: $finalComputerName"
    jamf setComputerName -name "$finalComputerName"
else
    echo "US user detected or default domain used. Computer name remains: $realComputerNameBase"
fi

exit 0