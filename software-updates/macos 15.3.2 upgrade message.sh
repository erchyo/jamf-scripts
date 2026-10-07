#!/bin/bash

/usr/local/bin/dialog  \
--moveable --position top --height 60% \
--centericon --icon "/Library/Application Support/MyCompany/Images/MyCompanyIcon.png" --overlayicon SF=macbook.gen2,colour=#EA9927,bgcolor=none  \
--title "An Important Message from MyCompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=light,size=40"  \
--message "Apple has released a critical security update for macOS 15.
Please go to Software Update (Click the Apple menu , choose System Settings, go to General, and select Software Update) and update to macOS 15.3.2 as soon as possible. The update should not take long but will require a restart to complete.

If you have any questions, please contact MyCompany IT via the IT portal.


Thank you. "  \
--bannerimage "/Library/Application Support/MyCompany/Images/BrandNewBlue.jpg" --bannertitle "An Important Message from MyCompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=bold,size=40"  \
--button1text "OK"  \
--infobuttontext "MyCompany IT support portal" --infobuttonaction "https://mycompany.atlassian.net/servicedesk/customer/portal/2"  \

exit -0
