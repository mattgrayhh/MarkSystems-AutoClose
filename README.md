# MarkSystems Auto-Close Reminder

Automated end-of-day reminder system that prompts users to close the MarkSystems ERP application before leaving the office. If users don't respond, the application is automatically closed to prevent issues with open sessions.

## Features

- **5-minute warning** at 4:55 PM (before 5 PM close)
- **Visual countdown timer** showing time remaining
- **"Need More Time" button** - adds 5 minutes (up to 3 extensions max)
- **"Close App Now" button** - immediately closes the application
- **Auto-close** when timer expires if no action taken
- **Smart detection** - only shows popup if MarkSystems is running
- **Logging** for troubleshooting

## How It Works

1. Scheduled task runs at **4:55 PM** local time
2. Script checks if MarkSystems is running
3. If running, displays a popup with 5-minute countdown
4. User can:
   - Click **"Need More Time"** to add 5 minutes (max 3 times = 15 min extra)
   - Click **"Close App Now"** to close immediately
   - Do nothing - app auto-closes when timer hits 0
5. Script logs all actions for troubleshooting

## Repository Structure

```
├── README.md
├── Windows/
│   ├── CloseMarksSystemsReminder.ps1   # Standalone script
│   ├── NinjaOne-Deploy.ps1             # NinjaOne deployment script
│   ├── NinjaOne-Uninstall.ps1          # NinjaOne removal script
│   ├── README-Windows.md               # Windows-specific docs
│   └── README-NinjaOne.md              # NinjaOne-specific docs
└── Mac/
    ├── CloseMarksSystemsReminder.sh    # Standalone script
    ├── com.brownhaven.closemarkssystems.plist  # LaunchAgent
    ├── Kandji-Deploy.sh                # Kandji deployment script
    ├── Kandji-Uninstall.sh             # Kandji removal script
    ├── README-Mac.md                   # Mac-specific docs
    └── README-Kandji.md                # Kandji-specific docs
```

---

## Windows Deployment (NinjaOne)

### Step 1: Add Script to NinjaOne

1. Go to **Administration > Library > Automation**
2. Click **Add > New Script**
3. Configure:
   - **Name:** `Deploy MarkSystems EOD Reminder`
   - **Language:** PowerShell
   - **Architecture:** All
   - **Run As:** Current Logged-in User ⚠️ *Critical - not System*
4. Paste the contents of `Windows/NinjaOne-Deploy.ps1`
5. Save

### Step 2: Deploy to Devices

**Option A: Add to Policy (Recommended for all devices)**
1. Go to **Administration > Policies**
2. Select your Windows workstation policy
3. Add the script to **Scheduled Scripts** to run once

**Option B: Run on Specific Devices**
1. Go to **Devices**
2. Select target Windows devices
3. Click **Run Script**
4. Select the deployment script
5. **Run as: Current User**

### Step 3: Verify Deployment

```powershell
# Check script exists
Test-Path "C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1"

# Check scheduled task exists
Get-ScheduledTask -TaskName "MarkSystems EOD Reminder"
```

### Windows Uninstall

1. Create a new script in NinjaOne using `Windows/NinjaOne-Uninstall.ps1`
2. Run as **Current User**
3. Deploy to target devices

---

## Mac Deployment (Kandji)

### Step 1: Add Script to Kandji

1. Go to **Library > Add New > Custom Script**
2. Configure:
   - **Name:** `Deploy MarkSystems EOD Reminder`
   - **Execution Frequency:** Run once per device
   - **Run As:** Root ⚠️ *Required for /Library access*
3. Paste the contents of `Mac/Kandji-Deploy.sh`
4. Save

### Step 2: Configure Privacy Permissions (Recommended)

The script needs Accessibility permissions to show dialogs. Pre-approve via PPPC:

1. Go to **Library > Add New > Privacy Preferences Policy Control**
2. Add entry:
   - **Identifier:** `/bin/bash`
   - **Code Requirement:** (leave default)
   - **App or Service:** Accessibility
   - **Access:** Allow
3. Add profile to your blueprint

*Without this, users will be prompted to grant permissions manually.*

### Step 3: Assign to Blueprint

1. Go to **Blueprints**
2. Select blueprint(s) for Mac users
3. Add the custom script
4. Save

### Step 4: Verify Deployment

```bash
# Check script exists
ls -la /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh

# Check LaunchAgent exists
ls -la /Library/LaunchAgents/com.brownhaven.closemarkssystems.plist

# Check if loaded (run as user)
launchctl list | grep closemarkssystems
```

### Mac Uninstall

1. Create a new custom script using `Mac/Kandji-Uninstall.sh`
2. Run as **Root**
3. Assign to blueprints

---

## Configuration

Both scripts have configurable variables at the top:

| Variable | Default | Description |
|----------|---------|-------------|
| `AppName` / `APP_NAME` | MarkSystems | Process name to detect |
| `CountdownMinutes` / `COUNTDOWN_SECONDS` | 5 min (300 sec) | Initial countdown |
| `ExtensionMinutes` / `EXTENSION_SECONDS` | 5 min (300 sec) | Time per extension |
| `MaxExtensions` / `MAX_EXTENSIONS` | 3 | Max extensions allowed |

### Changing the Schedule Time

**Windows:** Edit the scheduled task trigger time, or modify `NinjaOne-Deploy.ps1`:
```powershell
$Trigger = New-ScheduledTaskTrigger -Daily -At "4:55PM"
```

**Mac:** Edit the plist `Hour` and `Minute` values in `Kandji-Deploy.sh`:
```xml
<key>Hour</key>
<integer>16</integer>
<key>Minute</key>
<integer>55</integer>
```

### Timezone Considerations

Scripts run at the specified time in the **device's local timezone**.

If all employees must close at 5 PM EST regardless of location:
- Eastern Time: 4:55 PM (16:55)
- Central Time: 3:55 PM (15:55)
- Mountain Time: 2:55 PM (14:55)
- Pacific Time: 1:55 PM (13:55)

---

## Testing

### Windows
```powershell
# Manually trigger the scheduled task
Start-ScheduledTask -TaskName "MarkSystems EOD Reminder"

# Or run script directly
powershell.exe -ExecutionPolicy Bypass -File "C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1"
```

### Mac
```bash
# Run script directly
/bin/bash /Library/Scripts/BrownHaven/CloseMarksSystemsReminder.sh
```

---

## Troubleshooting

### Windows

**Popup doesn't appear:**
- Ensure scheduled task runs as **Current User**, not SYSTEM
- Ensure task is set to "Run only when user is logged on"
- Check that MarkSystems is actually running

**Check logs:**
```powershell
Get-Content "$env:TEMP\closemarkssystems.log"
```

**Verify process name:**
```powershell
# Run while MarkSystems is open
Get-Process | Where-Object { $_.Name -like "*mark*" }
```

### Mac

**Dialog doesn't appear:**
- Check Accessibility permissions in System Preferences
- Verify PPPC profile is deployed

**Check logs:**
```bash
cat /tmp/closemarkssystems.log
cat /tmp/closemarkssystems.error.log
```

**Verify process name:**
```bash
# Run while MarkSystems is open
ps aux | grep -i mark
```

**Check LaunchAgent status:**
```bash
launchctl list | grep closemarkssystems
```

---

## Important Notes

1. **Run as Current User (Windows):** The NinjaOne script MUST run as the logged-in user, not SYSTEM. Running as SYSTEM will execute the script but the GUI won't be visible.

2. **Run as Root (Mac):** The Kandji deployment script needs Root to write to `/Library`. The LaunchAgent itself runs as the logged-in user.

3. **Process Name:** If the app doesn't close properly, verify the exact process name matches `MarkSystems`. Use the troubleshooting commands above to find the correct name.

4. **Extension Limit:** Users can only extend 3 times (15 minutes total) to prevent abuse. After that, the "Need More Time" button is disabled.

5. **Graceful Close:** The script first attempts a graceful close (letting the app save), then force-kills if needed after a few seconds.

---

## License

Internal use only - BrownHaven
