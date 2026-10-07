#!/bin/sh

#computer_name=$(scutil --get ComputerName)
#computer_host_name=$(hostname 2>&1)
computer_host_name=$(scutil --get LocalHostName)

#echo "<result>$computer_name</result>"
echo "<result>$computer_host_name</result>"