#!/bin/bash
# Kandji Deployment Script for MarkSystems EOD Reminder
# Deploy via: Kandji > Library > Custom Scripts
# Run as: Root (requires admin to install to /Library)

SCRIPT_DIR="/Library/Scripts/BrownHaven"
SCRIPT_PATH="$SCRIPT_DIR/CloseMarksSystemsReminder.sh"
PLIST_TEMPLATE_DIR="/Library/LaunchAgents"
PLIST_NAME="com.brownhaven.closemarkssystems.plist"
PLIST_PATH="$PLIST_TEMPLATE_DIR/$PLIST_NAME"

# Create script directory
mkdir -p "$SCRIPT_DIR"

# Create the main reminder script
cat > "$SCRIPT_PATH" << 'MAINSCRIPT'
#!/bin/bash
# CloseMarksSystemsReminder.sh
# Reminds users to close MarksSystem ERP and force-closes after countdown

APP_NAME="MarkSystems"
APP_DISPLAY_NAME="MarkSystems"
COUNTDOWN_SECONDS=300
EXTENSION_SECONDS=300
MAX_EXTENSIONS=3

LOG_FILE="/tmp/closemarkssystems.log"
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"; }

is_app_running() {
    pgrep -x "$APP_NAME" > /dev/null 2>&1 || pgrep -f "$APP_NAME" > /dev/null 2>&1
}

close_app() {
    log "Attempting to close $APP_NAME"
    osascript -e "tell application \"$APP_DISPLAY_NAME\" to quit" 2>/dev/null
    sleep 2
    if is_app_running; then
        pkill -x "$APP_NAME" 2>/dev/null
        pkill -f "$APP_NAME" 2>/dev/null
        sleep 2
    fi
    if is_app_running; then
        log "Force killing"
        pkill -9 -x "$APP_NAME" 2>/dev/null
        pkill -9 -f "$APP_NAME" 2>/dev/null
    fi
    log "Close attempt complete"
}

if ! is_app_running; then
    log "App not running, exiting"
    exit 0
fi

log "Starting EOD reminder"
remaining=$COUNTDOWN_SECONDS
extensions_used=0

while [ $remaining -gt 0 ] && is_app_running; do
    minutes=$((remaining / 60))
    seconds=$((remaining % 60))
    time_display=$(printf "%d:%02d" $minutes $seconds)
    
    extensions_left=$((MAX_EXTENSIONS - extensions_used))
    if [ $extensions_left -gt 0 ]; then
        extend_button="Need More Time (+5 min, $extensions_left left)"
    else
        extend_button="No Extensions Remaining"
    fi

    response=$(osascript <<EOF
tell application "System Events"
    activate
    set dialogResult to display dialog "⚠️ End of Day Reminder

Please close $APP_DISPLAY_NAME before leaving.
The application will be closed automatically when the timer expires.

Time remaining: $time_display" with title "Close $APP_DISPLAY_NAME" buttons {"$extend_button", "Close App Now"} default button 2 giving up after 10
    if gave up of dialogResult then
        return "timeout"
    else
        return button returned of dialogResult
    end if
end tell
EOF
)

    case "$response" in
        *"Need More Time"*)
            if [ $extensions_used -lt $MAX_EXTENSIONS ]; then
                extensions_used=$((extensions_used + 1))
                remaining=$((remaining + EXTENSION_SECONDS))
                log "Extension granted ($extensions_used/$MAX_EXTENSIONS)"
            fi
            ;;
        "Close App Now")
            log "User requested close"
            close_app
            exit 0
            ;;
        *)
            remaining=$((remaining - 10))
            ;;
    esac

    if ! is_app_running; then
        log "App closed manually"
        exit 0
    fi
done

if is_app_running; then
    log "Timer expired, force closing"
    close_app
    osascript -e "display notification \"$APP_DISPLAY_NAME was closed automatically.\" with title \"End of Day\" sound name \"Glass\""
fi

log "Script complete"
exit 0
MAINSCRIPT

# Make script executable
chmod +x "$SCRIPT_PATH"

# Create the LaunchAgent plist (goes in /Library/LaunchAgents for all users)
cat > "$PLIST_PATH" << 'PLISTCONTENT'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.brownhaven.closemarkssystems</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>/Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>16</integer>
        <key>Minute</key>
        <integer>55</integer>
    </dict>
    <key>RunAtLoad</key>
    <false/>
    <key>StandardOutPath</key>
    <string>/tmp/closemarkssystems.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/closemarkssystems.error.log</string>
</dict>
</plist>
PLISTCONTENT

# Set correct permissions
chmod 644 "$PLIST_PATH"
chown root:wheel "$PLIST_PATH"

echo "Deployment complete."
echo "Script installed to: $SCRIPT_PATH"
echo "LaunchAgent installed to: $PLIST_PATH"
echo ""
echo "NOTE: LaunchAgent will be loaded for each user at next login."
echo "To load immediately for current user, run:"
echo "  launchctl load $PLIST_PATH"

exit 0
