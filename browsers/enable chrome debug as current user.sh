#!/bin/bash

loggedInUser=$(stat -f%Su /dev/console)
loggedInUID=$(id -u $loggedInUser)

/bin/launchctl asuser $loggedInUID sudo -iu $loggedInUser /Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome --enable-logging --v=1

exit -0