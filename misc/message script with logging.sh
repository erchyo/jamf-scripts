#!/bin/bash

set -x

/usr/local/bin/dialog \
--moveable --position top --height 60% \
--centericon --icon "/Library/Application Support/MyCompany/Images/MyCompanyIcon.png" --overlayicon SF=macbook.gen2,colour=#EA9927,bgcolor=none \
--title "An Important Message from MyCompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=light,size=40" \
--message "Please upgrade to macOS 15 as soon as possible.

All MyCompany macOS computers will be required to upgrade to macOS 15 Sequoia by July 7th, 2025.

For your convenience, the 'Software Update' button below will open Software Update on your computer. This will allow you to get ahead of the coming forced install deadline if you prefer.

Note: your computer will restart during the update, and the update should take approximately an hour to complete.

 If you have any questions, please contact MyCompany IT via the IT portal.

Thank you. " \
--bannerimage "/Library/Application Support/MyCompany/Images/BrandNewBlue.jpg" --bannertitle "An Important Message from MyCompany IT" --titlefont "name=SF Compact,colour=#EA9927,weight=bold,size=40" \
--button1text "Software Update" --button2text "Later" \
--infobuttontext "MyCompany IT support portal" --infobuttonaction "https://mycompany.atlassian.net/servicedesk/customer/portal/2" \
> /private/var/tmp/dialog.log 2>&1

# Store the exit code of dialog before it's overwritten by subsequent commands
DIALOG_EXIT_CODE=$?

# Log the action based on the dialog's exit code
{
    echo "--- Dialog Interaction Log - $(date) ---"
    case $DIALOG_EXIT_CODE in
        0)
            echo "User pressed 'Software Update'."
            # Open Software Update
            open "x-apple.systempreferences:com.apple.Software-Update-Settings.extension"
        ;;
        2)
            echo "User pressed 'Later'."
            # Button 2 processing here (e.g., snooze logic)
        ;;
        *)
            echo "Dialog was closed or an error occurred. Exit code: $DIALOG_EXIT_CODE"
        ;;
    esac
    echo "--- End of Log Entry ---"
} >> /private/var/tmp/dialog.log

exit 0