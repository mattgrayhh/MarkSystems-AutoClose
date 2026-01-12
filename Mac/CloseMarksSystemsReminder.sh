#!/bin/bash
# CloseMarksSystemsReminder.sh
# Schedule this to run at 4:55 PM EST via launchd
# Reminds users to close MarksSystem ERP and force-closes after countdown

# Configuration
APP_NAME="MarkSystems"           # Process name to look for
APP_DISPLAY_NAME="MarkSystems"   # Friendly name for display
COUNTDOWN_SECONDS=300            # 5 minutes
EXTENSION_SECONDS=300            # 5 minutes per extension
MAX_EXTENSIONS=3                 # Maximum number of extensions allowed

# Logging
LOG_FILE="/tmp/closemarkssystems.log"
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# Check if the application is running
is_app_running() {
    pgrep -x "$APP_NAME" > /dev/null 2>&1 || pgrep -f "$APP_NAME" > /dev/null 2>&1
}

# Force close the application
close_app() {
    log "Attempting to close $APP_NAME"
    
    # Try graceful close first with osascript
    osascript -e "tell application \"$APP_DISPLAY_NAME\" to quit" 2>/dev/null
    sleep 2

    # Try graceful close with pkill
    if is_app_running; then
        pkill -x "$APP_NAME" 2>/dev/null
        pkill -f "$APP_NAME" 2>/dev/null
        sleep 2
    fi

    # Force kill if still running
    if is_app_running; then
        log "Graceful close failed, force killing"
        pkill -9 -x "$APP_NAME" 2>/dev/null
        pkill -9 -f "$APP_NAME" 2>/dev/null
    fi
    
    log "Close attempt complete"
}

# Exit if app is not running
if ! is_app_running; then
    log "App not running, exiting"
    exit 0
fi

log "Starting EOD reminder - $APP_NAME is running"

# Main countdown loop
remaining=$COUNTDOWN_SECONDS
extensions_used=0

while [ $remaining -gt 0 ] && is_app_running; do
    minutes=$((remaining / 60))
    seconds=$((remaining % 60))
    time_display=$(printf "%d:%02d" $minutes $seconds)

    # Build button text based on extensions remaining
    extensions_left=$((MAX_EXTENSIONS - extensions_used))
    if [ $extensions_left -gt 0 ]; then
        extend_button="Need More Time (+5 min, $extensions_left left)"
    else
        extend_button="No Extensions Remaining"
    fi

    # Show dialog with timeout of 10 seconds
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
            log "User requested immediate close"
            close_app
            exit 0
            ;;
        "timeout"|*)
            remaining=$((remaining - 10))
            ;;
    esac

    # Check if app was closed manually
    if ! is_app_running; then
        log "App was closed manually"
        exit 0
    fi
done

# Timer expired - force close
if is_app_running; then
    log "Timer expired, force closing app"
    close_app

    # Notify user that app was closed
    osascript -e "display notification \"$APP_DISPLAY_NAME was closed automatically. Please save your work before end of day.\" with title \"End of Day\" sound name \"Glass\""
fi

log "Script complete"
exit 0
