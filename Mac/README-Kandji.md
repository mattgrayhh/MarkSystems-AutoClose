# Kandji Deployment Instructions

## Deploy to Mac Machines

### Step 1: Create the Custom Script in Kandji

1. Go to **Library > Add New > Custom Script**
2. Configure:
   - **Name:** `Deploy MarkSystems EOD Reminder`
   - **Execution Frequency:** Run once per device
   - **Run As:** Root (Important! Needs admin to write to /Library)
3. Paste the contents of `Kandji-Deploy.sh` into the script field
4. Save

### Step 2: Assign to Blueprint

1. Go to **Blueprints**
2. Select the blueprint(s) used by your Mac users
3. Add the custom script to the blueprint
4. Save and assign

### Step 3: Verify Deployment

Devices will receive the script on next check-in. Verify by:
```bash
# Check script exists
ls -la /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh

# Check LaunchAgent exists
ls -la /Library/LaunchAgents/com.brownhaven.closemarkssystems.plist

# Check if loaded
launchctl list | grep closemarkssystems
```

---

## Uninstall

1. Create another custom script using `Kandji-Uninstall.sh`
2. Run as **Root**
3. Assign to blueprints to remove from all devices

---

## Privacy Permissions (Important!)

The script uses AppleScript dialogs which require **Accessibility** permissions.

### Option A: Pre-approve via Kandji PPPC Profile (Recommended)
1. Go to **Library > Add New > Privacy Preferences Policy Control**
2. Add an entry for:
   - **Identifier:** `/bin/bash`
   - **Code Requirement:** Leave default
   - **App or Service:** Accessibility
   - **Access:** Allow
3. Add the profile to your blueprint

### Option B: Users Approve Manually
- First time the script runs, macOS will prompt the user
- They must go to System Preferences > Privacy & Security > Accessibility
- Add Terminal or allow the prompt

---

## Configuration

The script has these configurable values at the top:

| Variable | Default | Description |
|----------|---------|-------------|
| `APP_NAME` | MarkSystems | Process name to look for |
| `COUNTDOWN_SECONDS` | 300 | 5 minute initial countdown |
| `EXTENSION_SECONDS` | 300 | 5 minutes per extension |
| `MAX_EXTENSIONS` | 3 | Max extensions allowed (15 min total extra) |

To customize, edit the values in `Kandji-Deploy.sh` before deploying.

---

## Timezone Note

The LaunchAgent runs at **4:55 PM local time** (whatever timezone the Mac is set to).

If you need all Macs to close at 5 PM EST regardless of location:
- Pacific Time users: Change Hour to 13 (1:55 PM PT = 4:55 PM ET)
- Mountain Time: Change Hour to 14
- Central Time: Change Hour to 15
- Eastern Time: Keep at 16

---

## Verifying Process Name

Before deploying, verify the exact process name for MarkSystems:

1. Open MarkSystems on a Mac
2. Run in Terminal:
   ```bash
   ps aux | grep -i mark
   ```
3. Update `APP_NAME` in the script if different

---

## Troubleshooting

**Script doesn't run:**
```bash
# Check if LaunchAgent is loaded
launchctl list | grep closemarkssystems

# Check logs
cat /tmp/closemarkssystems.log
cat /tmp/closemarkssystems.error.log

# Manually test
/bin/bash /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh
```

**Dialog doesn't appear:**
- Check Accessibility permissions in System Preferences
- Ensure PPPC profile is deployed via Kandji

**Wrong time:**
- Verify Mac timezone: `systemsetup -gettimezone`
- LaunchAgent uses local time, not UTC
