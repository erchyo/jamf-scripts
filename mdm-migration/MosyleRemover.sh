#!/bin/bash

consoleuser=$(ls -l /dev/console | awk '{ print $3 }')
echo "logged in user is" $consoleuser
echo "Killing Mosyle install items"

#Mosyle Agent
launchctl unload -wF  /Library/LaunchAgents/com.mosyle.notification.center.app.launchd.plist
launchctl unload -wF  /Library/LaunchAgents/com.mosyle.auth.app.launchd.plist
launchctl unload -wF /Library/LaunchDaemons/com.mosyle.loader.app.launchd.plist
launchctl unload -wF /Library/LaunchDaemons/com.mosyle.manager.app.launchd.plist
launchctl unload -wF /Library/LaunchDaemons/com.mosyle.manager.notification.app.launchd.plist


folders=(

	"/Applications/Business.app"
	"/Applications/MosyleSecurity.app"
	"/Applications/Self-Service.app"
	"/Library/Application\ Support/Mosyle"
	"/Library/LaunchAgents/com.mosyle*"
	"/Library/LaunchDaemons/com.mosyle*"
	"/Library/Managed\ Preferences/*/com.mosyle*"
	"/Library/Managed\ Preferences/com.mosyle*"
	"/Library/Security/SecurityAgentPlugins/MosyleLogin.bundle"
	"/Users/$consoleuser/Library/Application\ Support/com.mosyle*"
	"/Users/$consoleuser/Library/Preferences/com.mosyle*"

)
search="*"

for i in "${folders[@]}"
do
	echo "removing folder ${i}"
	rm -rf "${i}"
done

pkgutil --forget com.mosyle.macos.security
pkgutil --forget com.mosyle.macos.Mosyle.Notification
pkgutil --forget com.mosyle.macos.mdm
pkgutil --forget com.mosyle.macos.mdm.agent
pkgutil --forget com.mosyle.macos.business
pkgutil --forget com.mosyle.macos.clamav
pkgutil --forget com.mosyle.macos.alert
pkgutil --forget com.mosyle.macos.auth
pkgutil --forget com.mosyle.macos.av
pkgutil --forget com.mosyle.macos.login
pkgutil --forget com.mosyle.macos.manager.notification
pkgutil --forget com.mosyle.macos.mdm.notificationcenter
pkgutil --forget com.mosyle.macos.mdm.tools.MosyleChangeFileIcon
pkgutil --forget com.mosyle.macos.manager.mdm
pkgutil --forget com.mosyle.macos.notificationcenter