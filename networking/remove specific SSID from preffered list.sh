#!/bin/sh

set -x

wservice=`/usr/sbin/networksetup -listallnetworkservices | grep -Ei '(Wi-Fi|AirPort)'`
echo $wservice
device=`/usr/sbin/networksetup -listallhardwareports | awk "/$wservice/,/Ethernet Address/" | awk 'NR==2' | cut -d " " -f 2`
echo $device

networksetup -removepreferredwirelessnetwork "$device" MyCompany Guest

exit -0



