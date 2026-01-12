# Windows Setup Instructions

## Manual Setup via Task Scheduler

### 1. Save the Script

Save `CloseMarksSystemsReminder.ps1` to:
```
C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1
```

### 2. Create Scheduled Task

1. Open **Task Scheduler** (search for it in Start menu)

2. Click **Create Task** (not "Create Basic Task")

3. **General Tab:**
   - Name: `MarkSystems EOD Reminder`
   - Select "Run only when user is logged on"
   - Do NOT check "Run with highest privileges"

4. **Triggers Tab:**
   - Click **New**
   - Begin the task: **On a schedule**
   - Daily, Start: **4:55:00 PM**
   - Check "Enabled"
   - Click OK

5. **Actions Tab:**
   - Click **New**
   - Action: **Start a program**
   - Program/script: `powershell.exe`
   - Add arguments: `-ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1"`
   - Click OK

6. **Conditions Tab:**
   - Uncheck "Start the task only if the computer is on AC power"

7. **Settings Tab:**
   - Check "Allow task to be run on demand"
   - Check "Run task as soon as possible after a scheduled start is missed"

8. Click **OK** to save

---

## Configuration

Edit the variables at the top of the script:

| Variable | Default | Description |
|----------|---------|-------------|
| `$AppName` | MarkSystems | Process name (without .exe) |
| `$AppDisplayName` | MarkSystems | Friendly name shown in dialog |
| `$CountdownMinutes` | 5 | Initial countdown |
| `$ExtensionMinutes` | 5 | Time added per extension |
| `$MaxExtensions` | 3 | Max extensions allowed |

### Finding the Process Name

1. Open Task Manager
2. Go to **Details** tab
3. Find MarkSystems when it's running
4. Use the name without `.exe`

---

## Testing

Run manually from PowerShell:
```powershell
powershell.exe -ExecutionPolicy Bypass -File "C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1"
```

Or trigger the scheduled task:
```powershell
Start-ScheduledTask -TaskName "MarkSystems EOD Reminder"
```

---

## Uninstall

```powershell
# Remove scheduled task
Unregister-ScheduledTask -TaskName "MarkSystems EOD Reminder" -Confirm:$false

# Remove script
Remove-Item "C:\ProgramData\BrownHaven\Scripts\CloseMarksSystemsReminder.ps1" -Force
```

---

## Troubleshooting

**Check if task exists:**
```powershell
Get-ScheduledTask -TaskName "MarkSystems EOD Reminder"
```

**Check logs:**
```powershell
Get-Content "$env:TEMP\closemarkssystems.log"
```

**Dialog doesn't appear:**
- Ensure task is set to "Run only when user is logged on"
- Ensure task is NOT set to "Run with highest privileges"
- Ensure it's running as the current user, not SYSTEM

**Verify process name:**
```powershell
# When MarkSystems is running:
Get-Process | Where-Object { $_.Name -like "*mark*" }
```
