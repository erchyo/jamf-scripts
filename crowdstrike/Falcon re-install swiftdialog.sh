#!/bin/bash

/usr/local/bin/dialog  \
--moveable --big  \
--centericon --icon "/Library/Application Support/MyCompany/Images/MyCompanyIcon.png" --overlayicon SF=macbook.gen2,colour=#EA9927,bgcolor=none  \
--title "An Important Message from Mycompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=light,size=40"  \
--message "The security software installed on your computer (Crowdstrike Falcon) is at the wrong version.  The latest version needs to be installed, to complete this installation correctly your computer needs to be restarted. This message precedes a policy that will run to uninstall your current copy of Falcon. On completion, you will get a message to restart your computer.  Please restart (not log out) as soon as possible so the next step of reinstalling the correct version of Falcon can proceed. If you have any questions please contact IT via the support portal. 
\n\n <br>--MyCompany IT"  \
--bannerimage "/Library/Application Support/MyCompany/Images/BrandNewBlue.jpg" --bannertitle "An Important Message from Mycompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=bold,size=40"  \
--button1text "OK"  \
--infobuttontext "IT Support portal" --infobuttonaction "https://mycompany.atlassian.net/servicedesk/customer/portal/2"

exit -0
