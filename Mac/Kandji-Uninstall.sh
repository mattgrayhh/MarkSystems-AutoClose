#!/bin/bash
# Kandji Uninstall Script for MarkSystems EOD Reminder
# Deploy via: Kandji > Library > Custom Scripts
# Run as: Root

SCRIPT_DIR="/Library/Scripts/BrownHaven"
SCRIPT_PATH="$SCRIPT_DIR/CloseMarksSystemsReminder.sh"
PLIST_PATH="/Library/LaunchAgents/com.brownhaven.closemarkssystems.plist"

# Unload the LaunchAgent for all logged-in users
for uid in $(ps -axo uid | sort -u); do
    if [ "$uid" -ge 500 ]; then
        launchctl asuser "$uid" launchctl unload "$PLIST_PATH" 2>/dev/null
    fi
done

# Remove the plist
rm -f "$PLIST_PATH"

# Remove the script
rm -f "$SCRIPT_PATH"

# Remove directory if empty
rmdir "$SCRIPT_DIR" 2>/dev/null

# Also clean up old locations if they exist (from previous deployments)
rm -f "/usr/local/bin/CloseMarksSystemsReminder.sh" 2>/dev/null
rm -f "/usr/local/bin/CloseMarkSystemsReminder.sh" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/com.company.closemarkssystems.plist" 2>/dev/null

echo "Uninstall complete."

exit 0
