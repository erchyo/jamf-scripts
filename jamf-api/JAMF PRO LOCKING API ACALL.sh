#!/bin/bash

lockCode=$(date +'%m%d%g')
echo "the jamf lock code is" $lockCode

userName="TEST"

curl --location --request GET "https://mycompany.jamfcloud.com/JSSResource/computers/match/name/$userName" \
--header 'Accept: application/json' \
--header 'Authorization: Basic YOUR_BASE64_CREDENTIALS_HERE'
