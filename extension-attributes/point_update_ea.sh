#!/bin/zsh

# Extension Attribute: macOS Point Update First Detection Date
# Scope: macOS 26.x devices
# Detects pending point updates (e.g., 26.4 → 26.5) via softwareupdate -l
# On first detection, stamps the date and update version into the plist.
# On subsequent runs for the same update, preserves the original stamp.
# Reports the first detection date to Jamf (used to calculate enforcement deadline).

PLIST="/Library/Preferences/com.mycompany.swupdates.plist"
CURRENT_DATE=$(date +%Y-%m-%d)
DEFAULTS=/usr/bin/defaults

# ── OS guard ──────────────────────────────────────────────────────────────────
OS_MAJOR=$(sw_vers -productVersion | cut -d'.' -f1)
if [[ "$OS_MAJOR" != "26" ]]; then
    echo "<result>Not applicable</result>"
    exit 0
fi

# ── Detect pending point updates ──────────────────────────────────────────────
SWU_OUTPUT=$(softwareupdate -l 2>/dev/null)
SWU_REGEX='Title: (macOS[^,]+), Version: ([0-9]+\.[0-9]+(\.[0-9]+)?)[, ]'

POINT_UPDATE_VERSION=""
POINT_UPDATE_TITLE=""

while IFS= read -r line; do
    if [[ "$line" =~ $SWU_REGEX ]]; then
        RAW_VERSION="$match[2]"
        PATCH_SEGMENT="$match[3]"    # non-empty only for 26.x.y minor updates
        VERSION_MAJOR=$(echo "$RAW_VERSION" | cut -d'.' -f1)

        # Accept only macOS 26 point updates (two-component version, no patch segment)
        if [[ "$VERSION_MAJOR" == "26" && -z "$PATCH_SEGMENT" ]]; then
            POINT_UPDATE_VERSION="$RAW_VERSION"
            POINT_UPDATE_TITLE="$match[1]"
        fi
    fi
done <<< "$SWU_OUTPUT"

# ── No point update present ───────────────────────────────────────────────────
if [[ -z "$POINT_UPDATE_VERSION" ]]; then
    # Remove stale keys so the enforcement policy starts clean on next detection
    $DEFAULTS delete "$PLIST" PointUpdateVersion        2>/dev/null
    $DEFAULTS delete "$PLIST" PointUpdateTitle          2>/dev/null
    $DEFAULTS delete "$PLIST" PointUpdateFirstDetected  2>/dev/null
    echo "<result>No pending point update</result>"
    exit 0
fi

# ── Read existing plist state ─────────────────────────────────────────────────
STORED_VERSION=$($DEFAULTS read "$PLIST" PointUpdateVersion       2>/dev/null)
STORED_DATE=$($DEFAULTS read "$PLIST"    PointUpdateFirstDetected 2>/dev/null)

if [[ "$STORED_VERSION" == "$POINT_UPDATE_VERSION" && -n "$STORED_DATE" ]]; then
    # Same update already tracked — preserve the original detection date
    FIRST_DETECTED="$STORED_DATE"
else
    # New update detected (or version rolled forward) — start the 7-day clock
    FIRST_DETECTED="$CURRENT_DATE"
    $DEFAULTS write "$PLIST" PointUpdateVersion       -string "$POINT_UPDATE_VERSION"
    $DEFAULTS write "$PLIST" PointUpdateTitle         -string "$POINT_UPDATE_TITLE"
    $DEFAULTS write "$PLIST" PointUpdateFirstDetected -string "$FIRST_DETECTED"
fi

echo "<result>$FIRST_DETECTED</result>"
exit 0
