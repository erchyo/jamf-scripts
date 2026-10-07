#!/bin/bash

#Mosyle Agent
launchctl unload -wF  /Library/LaunchAgents/com.mosyle.notification.center.app.launchd.plist
launchctl unload -wF  /Library/LaunchAgents/com.mosyle.auth.app.launchd.plist
launchctl unload -wF /Library/LaunchDaemons/com.mosyle.loader.app.launchd.plist
launchctl unload -wF /Library/LaunchDaemons/com.mosyle.manager.app.launchd.plist
launchctl unload -wF /Library/LaunchDaemons/com.mosyle.manager.notification.app.launchd.plist

rm -rf /Applications/Business.app
rm -rf /Applications/MosyleSecurity.app
rm -rf /Applications/Self-Service.app
rm -rf /Library/Application\ Support/Mosyle
rm -rf /Library/LaunchAgents/com.mosyle*
rm -rf /Library/LaunchDaemons/com.mosyle*
rm -rf /Library/Managed\ Preferences/*/com.mosyle*
rm -rf /Library/Managed\ Preferences/com.mosyle*
rm -rf /Library/Security/SecurityAgentPlugins/MosyleLogin.bundle
rm -rf /Users/*/Library/Application\ Support/com.mosyle*
rm -rf /Users/*/Library/Preferences/com.mosyle*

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
