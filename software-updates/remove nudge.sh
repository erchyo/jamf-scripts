
#!/bin/bash
# Nudge Python
#Remove folder
FILE="/Library/nudge"
if [ -d "$FILE" ]; then
	echo "$FILE exists, deleting"
	rm -rf "$FILE"
fi
#Remove LaunchAgent
FILE2="/Library/LaunchAgents/com.erikng.nudge.plist"
if [ -f "$FILE2" ]; then
	echo "$FILE2 exists, deleting"
	launchctl unload "$FILE2" &>/dev/null
	rm -rf "$FILE2"
fi
# Nudge Swift
#Remove app
FILE="/Applications/Utilities/Nudge.app"
if [ -d "$FILE" ]; then
	echo "$FILE exists, deleting"
	rm -rf "$FILE"
fi
# Remove LaunchAgent
FILE2="/Library/LaunchAgents/com.github.macadmins.Nudge.plist"
if [ -f "$FILE2" ]; then
	echo "$FILE2 exists, deleting"
	launchctl unload "$FILE2" &>/dev/null
	rm -rf "$FILE2"
fi