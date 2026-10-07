#!/bin/bash

currentUser=$(ls -l /dev/console | awk '/ / { print $3 }')
echo $currentUser
currentUser="$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )"
echo $currentUser