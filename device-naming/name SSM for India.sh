#!/bin/bash


set -x

# Finding the serial number of current Apple computer
serialNumber=$(ioreg -c IOPlatformExpertDevice -d 2 | awk -F\" '/IOPlatformSerialNumber/{print $(NF-1)}')

echo $serialNumber

currentUser=$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ { print $3 }' )

echo $currentUser

oktauser=$currentUser@mycompany.com

echo $oktauser

realComputerName=India-$serialNumber-$currentUser

echo $realComputerName

#in final script this is required, commented out for now
#jamf setComputerName -name $realComputerName
#jamf recon -endUsername $oktauser


exit 0