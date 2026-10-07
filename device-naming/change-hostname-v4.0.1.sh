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
#   <FIRST_INITIAL><LAST_NAME>-<SYSTEM_TYPE><ROLE>-<UNIQUE_Part_of_S/N>
#	  More details: https://mycompany.atlassian.net/wiki/spaces/EngEnv/pages/1450115121/Hostname+Convention
#
####################################################################################################
# Version: 4.0.1 Details: the script has used the Okta LDAP directory as an engineering role identity source.
# Created by Oleg Sokhan
####################################################################################################

set -x

# Get computer name
computerName=$( /usr/sbin/scutil --get ComputerName )
echo "Computer Name: $computerName"

# Finding the serial number of current Apple computer
serialNumber=$(ioreg -c IOPlatformExpertDevice -d 2 | awk -F\" '/IOPlatformSerialNumber/{print $(NF-1)}')
echo $serialNumber

# Member of Okta LDAP engineering group
# oktaMemberOfEngineering='cn=!All_Users - Engineers and Developers,ou=groups,dc=mycompany,dc=okta,dc=com'
oktaMemberOfEngineering='cn=!AU Engineers,ou=groups,dc=mycompany,dc=okta,dc=com'

# Extract the laptop owner via Jamf API request

# Variables
jssURL="https://mycompany.jamfcloud.com/"

apiUser="$4"
apiPass="$5"

# created base64-encoded credentials # printf "username:password" | iconv -t ISO-8859-1 | base64 -i -
encodedCredentials=$( printf "$apiUser:$apiPass" | /usr/bin/iconv -t ISO-8859-1 | /usr/bin/base64 -i - )

# generate an auth token
authToken=$( /usr/bin/curl "$jssURL/uapi/auth/tokens" \
--silent \
--request POST \
--header "Authorization: Basic $encodedCredentials" )

# parse authToken for token, omit expiration
token=$( /usr/bin/awk -F \" '{ print $4 }' <<< "$authToken" | /usr/bin/xargs )

#Getting the Jamf user name who was assigned computer
jamfUserInfo=$(curl -k ${jssURL}JSSResource/computers/serialnumber/${serialNumber}/subset/location -H "Accept: application/xml" -H "Authorization: Bearer ${token}")
jamfUserName=$(echo $jamfUserInfo | /usr/bin/awk -F'<username>|</username>' '{print $2}' | tr [A-Z] [a-z])

#Getting the Jamf user engineering group membership
jamfExtAttr=$(curl -k ${jssURL}JSSResource/computers/serialnumber/${serialNumber}/subset/extension_attributes -H "Accept: application/xml" -H "Authorization: Bearer ${token}")
jamfMemberOf=$(echo "$jamfExtAttr" | grep -o "$oktaMemberOfEngineering")

if [[ $jamfMemberOf == $oktaMemberOfEngineering ]]
    then
        role='e'
    else
        role='b'
fi

#   Create realComputerName based on MyCompany hostname convention
#   <FIRST_INITIAL><LAST_NAME>-<SYSTEM_TYPE><ROLE>-<UNIQUE_ID>
#	Condition check if the LDAP user name contains 'LAST' name

realComputerName=${jamfUserName::1}${jamfUserName##*.}'-m'$role'-'${serialNumber:4:5}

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
