#!/bin/bash
# Extension attribute to return current TZ
localtime=`/bin/ls -n /etc/localtime | awk -F"zoneinfo/" '/zoneinfo/{print $2}'`
echo "<result>$localtime</result>"
exit 0
