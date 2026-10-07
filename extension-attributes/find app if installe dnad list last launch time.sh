#!/bin/bash

application_name="your app here"

# Check if the application exists
if [ -d "/Applications/$application_name.app" ]; then
	# Get the last access time of the application
	last_access=$(mdls -name kMDItemLastUsedDate -raw "/Applications/$application_name.app")
	
	if [ -n "$last_access" ]; then
		# Convert the last access time to a human-readable format
		last_access_date=$(date -j -f "%Y-%m-%d %H:%M:%S %z" "$last_access" +"%Y-%m-%d %H:%M:%S")
		
		# Print the last access time
		echo "<result>$application_name was last accessed on $last_access_date.</result>"
	else
		echo "<result>Unable to retrieve the last access time of $application_name.</result>"
	fi
else
	echo "<result>$application_name is not installed on your system.</result>"
fi