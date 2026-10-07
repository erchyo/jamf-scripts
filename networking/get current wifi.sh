#!/bin/bash

currentWifi=`networksetup -getairportnetwork en0 | awk '{print $4}'`

echo $currentWifi