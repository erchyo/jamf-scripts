#!/bin/bash

set -x

checkSetupDone()    {

if [ ! -f /var/tmp/com.depnotify.provisioning.done ]
then
    echo "Depnotify hasn't run yet"
    exit 0
else
    echo "DEPnotify has run, allowing the at login script to run."
    
fi

touch ~/Desktop/FOO.txt

}

checkSetupDone
any other actions
#  actionitself()  then the command in brackets {}

exit 0 