#!/bin/zsh
# Preview script for Bootstrap Token Escrow dialogs
# Run locally as your own user — no sudo needed.
# Usage: ./preview_dialogs.sh [1|2|3|4|all]
#   1 = password prompt
#   2 = wrong password
#   3 = success
#   4 = failure
#   all (default) = show each in sequence

DIALOG="/usr/local/bin/dialog"

BANNER="/Users/eric.young/Desktop/Screenshots recordings & icons/ICONS/BrandNewBlue.jpg"
ICON="/Library/Application Support/MyCompany/Images/MyCompanyIcon.png"
TITLE_FONT="name=SF Compact,colour=#EA9927,weight=light,size=40"
APPTITLE="MyCompany IT"
OVERLAY_LOCK="SF=lock.shield.fill,weight=semibold,colour1=#ef9d51,colour2=#ef7951"
OVERLAY_WARN="SF=exclamationmark.lock.fill,weight=semibold,colour1=#ff3b30,colour2=#ff2d20"
OVERLAY_OK="SF=checkmark.shield.fill,weight=semibold,colour1=#34c759,colour2=#30b350"

SHOW="${1:-all}"

show_password_prompt() {
    echo "--- Dialog 1: Password prompt ---"
    "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_LOCK" \
        --centericon \
        --message "MyCompany IT requires a **one-time security setup** to enable automatic macOS updates on your device.\n\nEnter your **local Mac login password** to continue." \
        --messagefont "size=13" \
        --textfield "Mac Password,secure,required,prompt=Your Mac login password" \
        --button1text "Continue" \
        --button2text "Remind Me Later" \
        --height 420 \
        --moveable \
        --position center \
        --ontop \
        --quitkey k \
        --json
    echo "Exit: $?"
}

show_wrong_password() {
    echo "--- Dialog 2: Wrong password ---"
    "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_WARN" \
        --centericon \
        --message "The password you entered is incorrect.\n\nPlease try again and enter your current **Mac login password**." \
        --messagefont "size=14" \
        --button1text "OK" \
        --moveable \
        --ontop \
        --quitkey k
    echo "Exit: $?"
}

show_success() {
    echo "--- Dialog 3: Success ---"
    "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_OK" \
        --centericon \
        --message "Security configuration complete.\n\nYour Mac is now fully enrolled for managed software updates. Thank you." \
        --messagefont "size=14" \
        --button1text "Done" \
        --timer 30 \
        --timerbar \
        --moveable \
        --ontop \
        --quitkey k
    echo "Exit: $?"
}

show_failure() {
    echo "--- Dialog 4: Failure ---"
    "$DIALOG" \
        --bannerimage "$BANNER" \
        --bannertitle "$APPTITLE" \
        --title "$APPTITLE" \
        --titlefont "$TITLE_FONT" \
        --icon "$ICON" \
        --overlayicon "$OVERLAY_WARN" \
        --centericon \
        --message "Security configuration could not complete.\n\nPlease try again, or contact **IT Support** for assistance." \
        --messagefont "size=14" \
        --button1text "OK" \
        --moveable \
        --ontop \
        --quitkey k
    echo "Exit: $?"
}

case "$SHOW" in
    1) show_password_prompt ;;
    2) show_wrong_password ;;
    3) show_success ;;
    4) show_failure ;;
    all)
        show_password_prompt
        show_wrong_password
        show_success
        show_failure
        ;;
    *)
        echo "Usage: $0 [1|2|3|4|all]"
        exit 1
        ;;
esac
