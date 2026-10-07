#!/bin/bash

/usr/local/bin/dialog  \
--moveable --big  \
--centericon --icon "/Library/Application Support/MyCompany/Images/MyCompanyIcon.png" --overlayicon SF=macbook.gen2,colour=#EA9927,bgcolor=none  \
--title "An Important Message from Mycompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=light,size=40"  \
--message "If your Okta credentials have changed recently and you can no longer connect to the wifi,  \
\n\n<br> —MyCompany IT"  \
--bannerimage "/Library/Application Support/MyCompany/Images/BrandNewBlue.jpg" --bannertitle "An Important Message from Mycompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=bold,size=40"  \
dialog --video "https://www.youtube.com/embed/UjmaxCyJBc4?si=RohuPSUkuJsCbP1b"  \
--image "/Library/Application Support/MyCompany/Images/MyCompanyIcon.png"  \
--button1text "OK"  \
--infotext "This communication is sent directly via the management server and should be considered safe, if you have any questions or concerns please contact Mycompany IT via the support portal"  \
##--infobuttontext "IT Support portal" --infobuttonaction "https://mycompany.atlassian.net/servicedesk/customer/portal/2"  \	
##--infotext "what?"

exit -0
