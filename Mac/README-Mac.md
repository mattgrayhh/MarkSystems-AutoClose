# Mac Setup Instructions

## Installation Steps

### 1. Copy the script to a system location

```bash
# Create directory
sudo mkdir -p /Library/Scripts/BrownHaven

# Copy script
sudo cp CloseMarksSystemsReminder.sh /Library/Scripts/BrownHaven/

# Make it executable
sudo chmod +x /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh
```

### 2. Install the launchd plist

```bash
# Copy to LaunchAgents (runs for all users)
sudo cp com.brownhaven.closemarkssystems.plist /Library/LaunchAgents/

# Set correct ownership
sudo chown root:wheel /Library/LaunchAgents/com.brownhaven.closemarkssystems.plist

# Load the agent (for current user)
launchctl load /Library/LaunchAgents/com.brownhaven.closemarkssystems.plist
```

### 3. Grant Permissions

The first time the script runs, macOS will prompt for:
- **Accessibility permissions** for System Events
- Go to: System Preferences > Security & Privacy > Privacy > Accessibility
- Add Terminal (or the script) to the allowed list

## Configuration

Edit the script variables at the top:

| Variable | Default | Description |
|----------|---------|-------------|
| `APP_NAME` | MarkSystems | Process name (check with `ps aux \| grep -i mark`) |
| `APP_DISPLAY_NAME` | MarkSystems | Friendly name shown in dialog |
| `COUNTDOWN_SECONDS` | 300 | Initial countdown (5 minutes) |
| `EXTENSION_SECONDS` | 300 | Time added per extension |
| `MAX_EXTENSIONS` | 3 | Max times user can extend (prevents abuse) |

## Timezone Note

The plist uses local time. The script runs at **4:55 PM in whatever timezone the Mac is set to**.

If you need all Macs to close at 5 PM EST regardless of location:
- Pacific Time users: Change Hour to 13 (1:55 PM PT = 4:55 PM ET)
- Mountain Time: Change Hour to 14
- Central Time: Change Hour to 15
- Eastern Time: Keep at 16

## Testing

Run manually:
```bash
/bin/bash /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh
```

## Uninstall

```bash
# Unload the agent
launchctl unload /Library/LaunchAgents/com.brownhaven.closemarkssystems.plist

# Remove files
sudo rm /Library/LaunchAgents/com.brownhaven.closemarkssystems.plist
sudo rm /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh
sudo rmdir /Library/Scripts/BrownHaven
```

## Troubleshooting

Check logs:
```bash
cat /tmp/closemarkssystems.log
cat /tmp/closemarkssystems.error.log
```

Verify it's loaded:
```bash
launchctl list | grep closemarkssystems
```

Check process name:
```bash
# When MarkSystems is running, find the exact process name:
ps aux | grep -i mark
```
