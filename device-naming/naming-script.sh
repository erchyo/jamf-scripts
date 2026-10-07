#!/bin/bash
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
# Version: 3.0 Details: the script has used the Okta LDAP directory as an engineering role identity source.
# Created by Oleg Sokhan
####################################################################################################

set -x

# Get computer name
computerName=$( /usr/sbin/scutil --get ComputerName )
echo "Computer Name: $computerName"

# Capture the owner of /dev/console
currentUser=$(/bin/ls -l /dev/console | /usr/bin/awk '{print $3}')
echo $currentUser

# Finding the serial number of current Apple computer
serialNumber=$(ioreg -c IOPlatformExpertDevice -d 2 | awk -F\" '/IOPlatformSerialNumber/{print $(NF-1)}')
echo $serialNumber

# Member of LDAP engineering group
memberOfEngineering='cn=engineering,cn=groups,cn=accounts,dc=mycompany,dc=com'
oktaMemberOfEngineering='cn=!All_Users - Engineers and Developers,ou=groups,dc=mycompany,dc=okta,dc=com'

jsonLDAPfile='/etc/ldap_user_data.json'
echo $jsonLDAPfile

jsonResult=""
jamfMemberOf=""

# Check if /etc/ldap_user_data.json exists
if [[ -f $jsonLDAPfile ]]
then
    uid=$(python -c "import json; jsonInputDataFile=open('/etc/ldap_user_data.json', 'r'); jsonData=json.load(jsonInputDataFile); print (jsonData ['uid'])")
    echo $uid
        if [ $uid != $currentUser ]; then
            echo "The "$uid" from /etc/ldap_user_data.json and current user "$currentUser" doesn't match each other"
 #           exit 1
        else
            jsonResult=$(grep -o $memberOfEngineering /etc/ldap_user_data.json)
        fi
else

# Try to extract laptop owner via Jamf API request

  # Variables
    jssURL="https://mycompany.jamfcloud.com/"
    apiUser="mycompany.jamf.api"
    apiPass="YOUR_API_PASSWORD_HERE"

    #Getting the Jamf user name who was assigned computer
    jamfUserInfo=$(curl -k ${jssURL}JSSResource/computers/serialnumber/${serialNumber}/subset/location -H "Accept: application/xml" --user "${apiUser}:${apiPass}")
    jamfUserName=$(echo $jamfUserInfo | /usr/bin/awk -F'<username>|</username>' '{print $2}' | tr [A-Z] [a-z])

#    if [[ $jamfUserName != $currentUser ]]; then
#         echo "The "$jamfUserName" from Jamf and "$currentUser" doesn't match each other"
#         exit 1
#    else
    currentUser=${jamfUserName}
    jamfExtAttr=$(curl -k ${jssURL}JSSResource/computers/serialnumber/${serialNumber}/subset/extension_attributes -H "Accept: application/xml" --user "${apiUser}:${apiPass}")
    jamfMemberOf=$(echo "$jamfExtAttr" | grep -o "$oktaMemberOfEngineering")
#    fi
fi

if [[ $jsonResult == $memberOfEngineering ]] || [[ $jamfMemberOf == $oktaMemberOfEngineering ]]
    then
        role='e'
    else
        role='b'
fi

#   Create realComputerName based on MyCompany hostname convention
#   <FIRST_INITIAL><LAST_NAME>-<SYSTEM_TYPE><ROLE>-<UNIQUE_ID>
#	Condition check if the LDAP user name contains 'LAST' name

if [[ $currentUser == *.* ]]; then
	realComputerName=${currentUser::1}${currentUser##*.}'-m'$role'-'${serialNumber:4:5}
else
	realComputerName=${currentUser}'-m'$role'-'${serialNumber:4:5}
fi
echo $realComputerName


if [[ "${realComputerName}" != "${computerName}" ]]; then
    # set hostname and local hostname
	/usr/sbin/scutil --set ComputerName "$realComputerName"
	/usr/sbin/scutil --set HostName "$realComputerName"
	/usr/sbin/scutil --set LocalHostName "$realComputerName"

    # flush the DNS cache
    dscacheutil -flushcache

    jamf recon
fi

exit 0

