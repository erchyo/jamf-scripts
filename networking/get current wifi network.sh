#!/bin/sh

## Current Wi-Fi network
currentWifi=$(networksetup -getairportnetwork en0 | awk '{print $4}')
echo "<result>$currentWifi</result>"
