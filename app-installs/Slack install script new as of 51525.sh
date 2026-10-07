#!/bin/bash
##   Created by Shaquir Tannis on 6/12/19
##   Great help from Ian Davidson @iancd addressing Slack's version changes
##   Thanks to owen.pragel and anverhousseini from JamfNation
#### Edited 7/19/19 to address Slack releases.json removal
#### Edited 8/1/19 to address copy issues and point to Slack's RSS feed for latest version
#### Edited 5/15/25 to update download URL and add download progress

set -x

#To kill Slack, Input "kill" in Parameter 4
killSlack="$4"

#Find latest Slack version / Pulls Version from Slack for Mac download page
currentSlackVersion=$(/usr/bin/curl -sL 'https://slack.com/release-notes/mac/rss' | grep -o "Slack-[0-9]\.[0-9]\.[0-9]"  | cut -c 7-11 | head -n 1)

#Define the direct download URL
slackDownloadUrl='https://slack.com/api/desktop.latestRelease?redirect=1&variant=pkg&arch=universal'

#Install Slack function
install_slack() {

#Slack download variables
packageName="Slack.pkg"
slackPkgPath="/tmp/$packageName"

#Kills slack if "kill" in Parameter 4
if [ "$killSlack" = "kill" ];
then
  echo "=> Killing running Slack processes"
  pkill Slack*
fi

#Begin Download

#Downloads latest version of Slack with progress bar
echo "=> Downloading Slack from: $slackDownloadUrl to $slackPkgPath"
curl -L -o "$slackPkgPath" --progress-bar "$slackDownloadUrl"

#Checks if Slack is still running
if pgrep '[S]lack' && [ "$killSlack" != "kill" ]; then
  printf "Error: Slack is currently running! Please close Slack before installing.\n"
  exit 409
elif pgrep '[S]lack' && [ "$killSlack" = "kill" ]; then
  pkill Slack*
  sleep 5 # Give time for Slack to quit
fi

#Begin Installation
echo "=> Installing Slack package"
sudo installer -pkg "$slackPkgPath" -target /

#Clean up /tmp download
echo "=> Cleaning up temporary file"
rm -rf "$slackPkgPath"
}

#Fix Slack ownership function
assimilate_ownership() {
  echo "=> Assimilate ownership on '/Applications/Slack.app'"
  currentUser=$(scutil <<< "show State:/Users/ConsoleUser" | awk -F': ' '/[[:space:]]+Name[[:space:]]:/ { if ( $2 != "loginwindow" ) { print $2 }}')
  if [ -n "$currentUser" ]; then
    chown -R "$currentUser":staff "/Applications/Slack.app"
  else
    echo "=> Could not determine the current console user. Skipping ownership assimilation."
  fi
}

#Check if Slack is installed
if [ ! -d "/Applications/Slack.app" ]; then
  echo "=> Slack.app is not installed"
  install_slack
  assimilate_ownership

#If Slack version is not current install set permissions
elif [ "$currentSlackVersion" != "$(defaults read "/Applications/Slack.app/Contents/Info.plist" "CFBundleShortVersionString")" ]; then
  echo "=> Local Slack version is outdated. Current: $(defaults read "/Applications/Slack.app/Contents/Info.plist" "CFBundleShortVersionString"), Latest: $currentSlackVersion"
  install_slack
  assimilate_ownership

#If Slack is installed and up to date just adjust permissions
elif [ -d "/Applications/Slack.app" ]; then
    localSlackVersion=$(defaults read "/Applications/Slack.app/Contents/Info.plist" "CFBundleShortVersionString")
    if [ "$currentSlackVersion" = "$localSlackVersion" ]; then
      printf "Slack is already up-to-date. Version: %s\n" "$localSlackVersion"
      assimilate_ownership
      exit 0
  fi
fi