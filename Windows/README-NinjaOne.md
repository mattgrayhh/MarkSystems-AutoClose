# NinjaOne Deployment Instructions

## Deploy to Windows Machines

### Step 1: Create the Script in NinjaOne

1. Go to **Administration > Library > Automation**
2. Click **Add > New Script**
3. Configure:
   - **Name:** `Deploy MarkSystems EOD Reminder`
   - **Language:** PowerShell
   - **Architecture:** All
   - **Run As:** Current Logged-in User (Important!)
4. Paste the contents of `NinjaOne-Deploy.ps1`
5. Save the script

### Step 2: Create a Policy or Run Ad-Hoc

**Option A: Add to a Policy (Recommended)**
1. Go to **Administration > Policies**
2. Select your Windows workstation policy
3. Go to **Scheduled Scripts**
4. Add the deployment script to run once

**Option B: Run Ad-Hoc on Device Group**
1. Go to **Devices**
2. Filter/select your target Windows devices
3. Click **Run Script**
4. Select the deployment script
5. Run as **Current User**

### Step 3: Verify Deployment

After deployment, verify:
```powershell
# Check script exists
Test-Path "C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1"

# Check scheduled task
Get-ScheduledTask -TaskName "MarkSystems EOD Reminder"
```

---

## Uninstall

1. Create another script in NinjaOne using `NinjaOne-Uninstall.ps1`
2. Run as **Current User**
3. Run it on target devices to remove the script and scheduled task

---

## Configuration

The script has these configurable values:

| Variable | Default | Description |
|----------|---------|-------------|
| `$AppName` | MarkSystems | Process name to look for |
| `$CountdownMinutes` | 5 | Initial countdown |
| `$ExtensionMinutes` | 5 | Time per extension |
| `$MaxExtensions` | 3 | Max extensions (prevents abuse) |

To customize, edit the values inside the `$ScriptContent` block in `NinjaOne-Deploy.ps1` before deploying.

---

## Important Notes

### Run As Current User
The script **MUST** run as the logged-in user (not SYSTEM) so the popup appears on their screen. If it runs as SYSTEM, the GUI won't be visible.

### Multiple Users
If multiple users log into the same PC, the scheduled task is created for the user who was logged in during deployment. For shared workstations, consider deploying per-user or using a different approach.

### Timezone
The 4:55 PM trigger uses the PC's **local time**. If employees are in different timezones and you need everyone to stop at the same absolute time, adjust per-location.

---

## Verifying Process Name

Before deploying to all machines, verify the exact process name:

1. Open MarkSystems on a Windows PC
2. Open Task Manager > Details tab
3. Find the process name (without .exe)
4. Update `$AppName` in the script if different

```powershell
# Or via PowerShell when app is running:
Get-Process | Where-Object { $_.Name -like "*mark*" }
```

---

## Troubleshooting

**Popup doesn't appear:**
1. Verify the scheduled task exists:
   ```powershell
   Get-ScheduledTask -TaskName "MarkSystems EOD Reminder"
   ```
2. Check the task is set to run as the current user, not SYSTEM
3. Manually trigger:
   ```powershell
   Start-ScheduledTask -TaskName "MarkSystems EOD Reminder"
   ```

**Check logs:**
```powershell
Get-Content "$env:TEMP\closemarkssystems.log"
```

**Wrong process name:**
- If the app doesn't close, the process name might be wrong
- Check running processes when the app is open
- Update `$AppName` in the script

**Task runs but nothing happens:**
- MarkSystems might not be running at 4:55 PM
- The script exits silently if the app isn't running (by design)
