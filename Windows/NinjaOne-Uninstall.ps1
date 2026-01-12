# NinjaOne Uninstall Script for MarkSystems EOD Reminder
# Run via NinjaOne to remove the script and scheduled task

$TaskName = "MarkSystems EOD Reminder"
$InstallPath = "$env:ProgramData\BrownHaven\Scripts"
$ScriptPath = "$InstallPath\CloseMarksSystemsReminder.ps1"

# Remove scheduled task
Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue

# Remove script file
if (Test-Path $ScriptPath) {
    Remove-Item -Path $ScriptPath -Force
}

# Remove directory if empty
if ((Test-Path $InstallPath) -and ((Get-ChildItem $InstallPath | Measure-Object).Count -eq 0)) {
    Remove-Item -Path $InstallPath -Force -Recurse
}

# Remove parent directory if empty
$ParentPath = "$env:ProgramData\BrownHaven"
if ((Test-Path $ParentPath) -and ((Get-ChildItem $ParentPath | Measure-Object).Count -eq 0)) {
    Remove-Item -Path $ParentPath -Force -Recurse
}

# Also clean up old locations if they exist (from previous deployments)
$OldPath = "$env:ProgramData\CompanyScripts\CloseMarkSystemsReminder.ps1"
if (Test-Path $OldPath) {
    Remove-Item -Path $OldPath -Force
}

Write-Output "Uninstall complete. Script and scheduled task removed."
