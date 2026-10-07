#!/bin/bash

username=`ls -l /dev/console | cut -d " " -f 4`\ 

echo "Assigning to user:" $username

/usr/local/jamf/bin/jamf recon -endUsername $username

