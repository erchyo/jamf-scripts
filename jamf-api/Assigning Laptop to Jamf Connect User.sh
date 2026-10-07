#!/bin/bash
#
####################################################################################################
#
# Assign the laptop to active Jamf connect user
#
####################################################################################################
# HISTORY Version: 2.0 
# Edited by Eric Young
####################################################################################################

set -x


username=`ls -l /dev/console | cut -d " " -f 4`\ 

echo "Assigning to user:" $username

/usr/local/jamf/bin/jamf recon -endUsername $username

