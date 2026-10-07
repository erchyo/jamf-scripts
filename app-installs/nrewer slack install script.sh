#!/bin/bash
##  Created by Shaquir Tannis on 6/12/19
##  Great help from Ian Davidson @iancd addressing Slack's version changes
##  Thanks to owen.pragel and anverhousseini from JamfNation
#### Edited 7/19/19 to address Slack releases.json removal
#### Edited 8/1/19 to address copy issues and point to Slack's RSS feed for latest version
##### Edited 11/2/21 to add support for arm / m1 arch and double digit versioning from currentSlackVersion
###### Edited 06/23/22 to add 3 digit build number versioning and to stop script if curl fails

#To kill Slack, Input "kill" in Parameter 4 
killSlack="$4"

#Find latest Slack version / Pulls Version from Slack for Mac download page
#fixed latest for double digit middle 11/2/21
#fixed latest for triple digit end 06/23/22
currentSlackVersion=$(/usr/bin/curl -sL 'https://slack.com/release-notes/mac/rss' | grep -o "Slack-[0-9]\.[0-9][0-9]\.[0-9][0-9][0-9]" | cut -c 7-14 | head -n 1)

#Install Slack function
install_slack() {

#Slack download variables
archType="$(/usr/bin/arch)"
if [ $archType == "i386" ]; then
    echo "**** Intel System ****"
    slackDownloadUrl=$(curl "https://slack.com/ssb/download-osx" -s -L -I -o /dev/null -w '%{url_effective}')
elif [ $archType == "arm64" ]; then
    echo "**** arm System ****"
    slackDownloadUrl=$(curl "https://slack.com/ssb/download-osx-silicon" -s -L -I -o /dev/null -w '%{url_effective}')
else
    echo "**** Unknown Architecture ****"
fi
dmgName=$(printf "%s" "${slackDownloadUrl[@]}" | sed 's@.*/@@')
slackDmgPath="/Users/Shared/$dmgName"


#Kills slack if "kill" in Parameter 4 
if [ "$killSlack" = "kill" ];
then
pkill Slack*
fi

#Begin Download

#Downloads latest version of Slack
curl -L -o "$slackDmgPath" "$slackDownloadUrl" || exit 1

#Mounts the .dmg
hdiutil attach -nobrowse $slackDmgPath

#Checks if Slack is still running
if pgrep '[S]lack' && [ "$killSlack" != "kill" ]; then
    printf "Error: Slack is currently running!\n"

elif pgrep '[S]lack' && [ "$killSlack" = "kill" ]; then
    pkill Slack*
    sleep 10
    if pgrep '[S]lack' && [ "$killSlack" != "kill" ]; then
        printf "Error: Slack is still running!  Please try again later.\n"
        exit 409
    fi
fi

# Remove the existing Application
    rm -rf /Applications/Slack.app

#Copy the update app into applications folder
    ditto -rsrc /Volumes/Slack*/Slack.app /Applications/Slack.app

#Unmount and eject dmg
    mountName=$(diskutil list | grep Slack | awk '{ print $3 }')
	hdiutil detach -force /Volumes/Slack*/
	if [ -z /Volumes/"$mountName" ]; then
		echo "nothing to unmount"
	else
		echo "unmounting $mountName"
		diskutil eject /Volumes/$mountName
	fi

#Clean up /tmp download
    rm -rf "$slackDmgPath"
}

#Fix Slack ownership function
assimilate_ownership() {
    echo "=> Assimilate ownership on '/Applications/Slack.app'"
    chown -R $(scutil <<< "show State:/Users/ConsoleUser" | awk -F': ' '/[[:space:]]+Name[[:space:]]:/ { if ( $2 != "loginwindow" ) { print $2 }}'):staff "/Applications/Slack.app"
}

#Check if Slack is installed
if [ ! -d "/Applications/Slack.app" ]; then
    echo "=> Slack.app is not installed"
    install_slack
    assimilate_ownership

#If Slack version is not current install set permissions
elif [ "$currentSlackVersion" != `defaults read "/Applications/Slack.app/Contents/Info.plist" "CFBundleShortVersionString"` ]; then
    install_slack
    assimilate_ownership

#If Slack is installed and up to date just adjust permissions
elif [ -d "/Applications/Slack.app" ]; then
        localSlackVersion=$(defaults read "/Applications/Slack.app/Contents/Info.plist" "CFBundleShortVersionString")
        if [ "$currentSlackVersion" = "$localSlackVersion" ]; then
            printf "Slack is already up-to-date. Version: %s" "$localSlackVersion"      
assimilate_ownership            
            exit 0
    fi
fi