ssm#!/bin/bash
####################################################################################################
#
# Update the Computer name, the Hostname and the Local Hostname
#
####################################################################################################
#
# DESCRIPTION
#
#   Update the Computer name, the Hostname and the Local Hostname
#   based on MyCompany Hostname Convention
#   <FIRST_INITIAL><LAST_NAME>-<SYSTEM_TYPE><ROLE>-<UNIQUE_ID>
#	More details: https://mycompany.atlassian.net/wiki/spaces/EngEnv/pages/1450115121/Hostname+Convention
#
####################################################################################################
# Version: 4 Details: the script has used the Okta LDAP directory as an engineering role identity source.
# Created by Oleg Sokhan
# Modified by Eric young and David Raabe from jamf :-)
####################################################################################################

set -x

# Finding the serial number of current Apple computer
serialNumber=$(ioreg -c IOPlatformExpertDevice -d 2 | awk -F\" '/IOPlatformSerialNumber/{print $(NF-1)}')
echo $serialNumber

# $4 defines what character is set for the role e or b depending on the workflow used
role="$4"
# $# is username as defined by jamf
jamfUserName="$3"

#   Create realComputerName based on MyCompany hostname convention
#   <FIRST_INITIAL><LAST_NAME>-<SYSTEM_TYPE><ROLE>-<UNIQUE_ID>
#	Condition check if the LDAP user name contains 'LAST' name

realComputerName=${jamfUserName::1}${jamfUserName##*.}'-m'$role'-'${serialNumber:4:5}

echo $realComputerName

#in final script this is required, commented out for now
#jamf setComputerName -name $realComputerName

exit 0

