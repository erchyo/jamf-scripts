#!/bin/bash
pkgfile="GoogleChrome.pkg"
logfile="/Library/Logs/GoogleChromeInstallScript.log"
# Intel Only App
#url='https://dl.google.com/chrome/mac/stable/gcem/GoogleChrome.pkg'
# Intel/ARM Universal App
url='https://dl.google.com/dl/chrome/mac/universal/stable/gcem/GoogleChrome.pkg'
/bin/echo "--" >> ${logfile}
/bin/echo "`date`: Downloading latest version." >> ${logfile}
/usr/bin/curl -s -o /tmp/${pkgfile} ${url}
/bin/echo "`date`: Installing..." >> ${logfile}
/usr/sbin/installer -pkg /tmp/GoogleChrome.pkg -target /
/bin/sleep 5
/bin/echo "`date`: Deleting package installer." >> ${logfile}
/bin/rm /tmp/"${pkgfile}"
killall Google\ Chrome
sleep 2
Open /Applications/Google\ Chrome.app/

exit 0