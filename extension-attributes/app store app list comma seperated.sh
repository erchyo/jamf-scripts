#!/bin/bash

appstore=$(find /Applications -path '*Contents/_MASReceipt/receipt' -maxdepth 4 -print | sed 's#.app/Contents/_MASReceipt/receipt#.app#g; s#/Applications/##' | tr '\n' ',')


echo "<result>$appstore</result>"




#oleg@Ollies-Pro ~ % find /Applications -path '*Contents/_MASReceipt/receipt' -maxdepth 4 -print | sed 's#.app/Contents/_MASReceipt/receipt#.app#g; s#/Applications/##' | tr '\n' ','
#Telegram Lite.app,1Password.app,Numbers.app,Microsoft Remote Desktop.app,iMovie.app,Mactracker.app,ABBYY Lingvo Russian-English.app,Keynote.app,LanScan.app,Bitwarden.app,Pages.app,WiFi Explorer.app,Shazam.app,Developer.app,Evernote.app,Skitch.app,Slack.app,%     