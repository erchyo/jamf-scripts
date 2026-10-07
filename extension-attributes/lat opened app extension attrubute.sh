#!/bin/bash

Application="/Applications/BBEdit.app"
if [ -e "$Application" ]; then
	lastOpen=`mdls "$Application" -name kMDItemLastUsedDate | awk '{print $3,$4}'`
	echo "<result>$lastOpen</result>"
fi


##/Applications/BBEdit.app