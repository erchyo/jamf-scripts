#!/bin/bash

############
############
############  TechTonic, LLC
############  2020
############
############  Updated and maintained by
############  Eric Young
############  Scott Morabito
############
############

#initial settings
JAMFBIN=$(/usr/bin/which jamf)
CURRENTUSER=$(python -c 'from SystemConfiguration import SCDynamicStoreCopyConsoleUser; import sys; username = (SCDynamicStoreCopyConsoleUser(None, None, None) or [None])[0]; username = [username,""][username in [u"loginwindow", None, u""]]; sys.stdout.write(username + "\n");')
DNLOG=/var/tmp/depnotify.log
rm -Rf $DNLOG
rm /var/tmp/ConfigDone

#completion BOM
rm /var/tmp/com.depnotify.provisioning.done

/usr/bin/caffeinate -d -i -m -u &
caffeinatepid=$!

# Setup DEPNotify
echo "Command: MainTitle: Welcome to MyCompany" >> $DNLOG
echo "Status: Installing some stuff..." >> $DNLOG
echo "Command: Image: /Library/Application Support/MyCompanyProvision/mycompany.png" >> $DNLOG

sudo -u "$CURRENTUSER" /Library/Application\ Support/MyCompanyProvision/DEPNotify.app/Contents/MacOS/DEPNotify -jamf -fullScreen &
#sudo -u "$CURRENTUSER" /Library/Application\ Support/MyCompanyProvision/DEPNotify.app/Contents/MacOS/DEPNotify -jamf &
#sudo -u "$CURRENTUSER" /var/tmp/DEPNotify.app/Contents/MacOS/DEPNotify -jamf &

sleep 10

echo "Command: MainTitle: Preparing Device for Deployment" >> $DNLOG
echo "Command: WindowTitle: MyCompany Application Suite Install" >> $DNLOG
echo "Command: MainTextImage: /Library/Application Support/MyCompanyProvision/globe.gif" >> $DNLOG
echo "Command: Image: /Library/Application Support/MyCompanyProvision/mycompany.png" >> $DNLOG

sleep 2

# total number of steps
#echo "Command: Determinate: 100" >> $DNLOG

# Install Step
echo "Status: Installing..." >> $DNLOG
#$JAMFBIN policy -event jamftools

# Phase 1 - static policies
sleep 1

# Install Step
echo "Status: Installing Google Chrome" >> $DNLOG
$JAMFBIN policy -event Zero-Rec.Browser.Chrome
sleep 5

# Install Step
echo "Status: Installing FireFox" >> $DNLOG
$JAMFBIN policy -event Zero-Rec.Browser.Firefox
sleep 5

# Install Step
echo "Status: Installing Slack" >> $DNLOG
$JAMFBIN policy -event Zero-Rec.Comm.Slack
sleep 5

# Install Step
echo "Status: Installing Zoom" >> $DNLOG
$JAMFBIN policy -event Zero-Rec.Comm.Zoom
sleep 5

# Install Step
echo "Status: Installing Microsoft Office" >> $DNLOG
$JAMFBIN policy -event Zero-Rec.Prod.Office
sleep 5

# Install Step
echo "Status: Installing MyCompany Background" >> $DNLOG
$JAMFBIN policy -event Zero-Res.UserEnv.Wallpaper
sleep 5

# Install Step
echo "Status: Installing Malware Protection" >> $DNLOG
$JAMFBIN policy -event Zero-SecureAccess.App.Cortex
sleep 5

# Install Step
echo "Status: Installing Global Protect VPN" >> $DNLOG
$JAMFBIN policy -event Zero-SecureAccess.App.GlobalProtect
sleep 5

# Install Step
echo "Status: Installing Critical Updates" >> $DNLOG
$JAMFBIN policy -event Zero-REC.SoftwareUpdate
sleep 10
#done

#
# Phase 3 - Wait for completion token
#  

while [[ ! -f /Library/InitialConfiguration/.InitialConfigurationComplete ]];do
mydate=$(date)

echo "Status: Waiting for complete verification $mydate" >> $DNLOG
$JAMFBIN policy -event configCompleteWrite
sleep 10
done


echo "Command: ContinueButton: Complete" >> $DNLOG
echo "Command: MainTitle: Setup Complete. Welcome to MyCompany" >> $DNLOG
#echo "Command: MainText: Your device setup has been completed. You may now continue to use your Mac." >> $DNLOG
echo "Command: MainText: Your device setup has been completed. The system will reboot and then you can continue to use your Mac." >> $DNLOG

echo "Status: Activated" >> $DNLOG

DNPLIST=/var/tmp/com.depnotify.provisioning.done
	# hold here until the user enters something
	while : ; do
		[[ -f $DNPLIST ]] && break
		sleep 1
	done

launchctl unload /Library/LaunchDaemons/com.JAMF.InitialConfig.plist
rm /Library/InitialConfiguration/com.JAMF.InitialConfig.plist


#echo "Command: RestartNow:" >> $DNLOG

echo "Command: Quit: Installation complete!" >> $DNLOG

# Remove DEPNotify and the logs
#rm -Rf /var/tmp/DEPNotify.app
rm -Rf $DNLOG

reboot -n
exit 0