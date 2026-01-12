# NinjaOne Deployment Script for MarkSystems EOD Reminder
# Run this ONCE via NinjaOne to install the script and scheduled task
# Run as: Current User (not System) - Important for GUI visibility

$ScriptName = "CloseMarksSystemsReminder.ps1"
$TaskName = "MarkSystems EOD Reminder"
$InstallPath = "$env:ProgramData\BrownHaven\Scripts"
$ScriptPath = "$InstallPath\$ScriptName"

# Create install directory
if (-not (Test-Path $InstallPath)) {
    New-Item -ItemType Directory -Path $InstallPath -Force | Out-Null
}

# The main script content (embedded for single-file deployment)
$ScriptContent = @'
# CloseMarksSystemsReminder.ps1
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$AppName = "MarkSystems"
$AppDisplayName = "MarkSystems"
$CountdownMinutes = 5
$ExtensionMinutes = 5
$MaxExtensions = 3

$LogFile = "$env:TEMP\closemarkssystems.log"
function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$timestamp - $Message" | Out-File -FilePath $LogFile -Append
}

function Test-AppRunning {
    $process = Get-Process -Name $AppName -ErrorAction SilentlyContinue
    return $null -ne $process
}

function Close-App {
    Write-Log "Attempting to close $AppName"
    $processes = Get-Process -Name $AppName -ErrorAction SilentlyContinue
    if ($processes) {
        foreach ($proc in $processes) {
            try {
                $proc.CloseMainWindow() | Out-Null
                Start-Sleep -Seconds 2
                if (!$proc.HasExited) {
                    Write-Log "Force killing PID $($proc.Id)"
                    $proc | Stop-Process -Force
                }
            } catch {
                Write-Log "Error: $_"
            }
        }
    }
    Write-Log "Close attempt complete"
}

function Show-Notification {
    param([string]$Title, [string]$Message)
    try {
        [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
        [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
        $template = @"
<toast><visual><binding template="ToastText02"><text id="1">$Title</text><text id="2">$Message</text></binding></visual></toast>
"@
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml($template)
        $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("MarkSystems EOD").Show($toast)
    } catch {
        $balloon = New-Object System.Windows.Forms.NotifyIcon
        $balloon.Icon = [System.Drawing.SystemIcons]::Warning
        $balloon.BalloonTipTitle = $Title
        $balloon.BalloonTipText = $Message
        $balloon.Visible = $true
        $balloon.ShowBalloonTip(5000)
        Start-Sleep -Seconds 5
        $balloon.Dispose()
    }
}

if (-not (Test-AppRunning)) { Write-Log "App not running"; exit 0 }

Write-Log "Starting EOD reminder"
$script:extensionsUsed = 0

$form = New-Object System.Windows.Forms.Form
$form.Text = "End of Day Reminder"
$form.Size = New-Object System.Drawing.Size(450, 220)
$form.StartPosition = "CenterScreen"
$form.TopMost = $true
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.BackColor = [System.Drawing.Color]::White

$iconLabel = New-Object System.Windows.Forms.Label
$iconLabel.Text = [char]::ConvertFromUtf32(0x26A0)
$iconLabel.Font = New-Object System.Drawing.Font("Segoe UI", 28)
$iconLabel.Location = New-Object System.Drawing.Point(20, 20)
$iconLabel.Size = New-Object System.Drawing.Size(60, 60)
$form.Controls.Add($iconLabel)

$messageLabel = New-Object System.Windows.Forms.Label
$messageLabel.Text = "Please close $AppDisplayName before leaving.`nThe application will be closed automatically when the timer expires."
$messageLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$messageLabel.Location = New-Object System.Drawing.Point(85, 25)
$messageLabel.Size = New-Object System.Drawing.Size(340, 50)
$form.Controls.Add($messageLabel)

$countdownLabel = New-Object System.Windows.Forms.Label
$countdownLabel.Text = "Time remaining: 5:00"
$countdownLabel.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$countdownLabel.ForeColor = [System.Drawing.Color]::DarkRed
$countdownLabel.Location = New-Object System.Drawing.Point(85, 80)
$countdownLabel.Size = New-Object System.Drawing.Size(300, 30)
$form.Controls.Add($countdownLabel)

$extendButton = New-Object System.Windows.Forms.Button
$extendButton.Text = "Need More Time (3 left)"
$extendButton.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$extendButton.Size = New-Object System.Drawing.Size(180, 35)
$extendButton.Location = New-Object System.Drawing.Point(50, 130)
$extendButton.BackColor = [System.Drawing.Color]::LightBlue
$form.Controls.Add($extendButton)

$closeNowButton = New-Object System.Windows.Forms.Button
$closeNowButton.Text = "Close App Now"
$closeNowButton.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$closeNowButton.Size = New-Object System.Drawing.Size(140, 35)
$closeNowButton.Location = New-Object System.Drawing.Point(250, 130)
$closeNowButton.BackColor = [System.Drawing.Color]::LightCoral
$form.Controls.Add($closeNowButton)

$script:secondsRemaining = $CountdownMinutes * 60
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000

function Update-ExtendButton {
    $left = $MaxExtensions - $script:extensionsUsed
    if ($left -gt 0) { $extendButton.Text = "Need More Time ($left left)"; $extendButton.Enabled = $true }
    else { $extendButton.Text = "No Extensions Left"; $extendButton.Enabled = $false }
}

$timer.Add_Tick({
    $script:secondsRemaining--
    if (-not (Test-AppRunning)) { Write-Log "App closed manually"; $timer.Stop(); $timer.Dispose(); $form.Close(); return }
    $minutes = [math]::Floor($script:secondsRemaining / 60)
    $seconds = $script:secondsRemaining % 60
    $countdownLabel.Text = "Time remaining: {0}:{1:D2}" -f $minutes, $seconds
    if ($script:secondsRemaining -le 60) { $countdownLabel.ForeColor = [System.Drawing.Color]::Red }
    elseif ($script:secondsRemaining -le 120) { $countdownLabel.ForeColor = [System.Drawing.Color]::OrangeRed }
    if ($script:secondsRemaining -le 0) {
        Write-Log "Timer expired"
        $timer.Stop(); $timer.Dispose(); Close-App
        Show-Notification -Title "End of Day" -Message "$AppDisplayName was closed automatically."
        $form.Close()
    }
})

$extendButton.Add_Click({
    if ($script:extensionsUsed -lt $MaxExtensions) {
        $script:extensionsUsed++
        $script:secondsRemaining += ($ExtensionMinutes * 60)
        $countdownLabel.ForeColor = [System.Drawing.Color]::DarkRed
        $minutes = [math]::Floor($script:secondsRemaining / 60)
        $seconds = $script:secondsRemaining % 60
        $countdownLabel.Text = "Time remaining: {0}:{1:D2}" -f $minutes, $seconds
        Write-Log "Extension $($script:extensionsUsed)/$MaxExtensions"
        Update-ExtendButton
    }
})

$closeNowButton.Add_Click({ Write-Log "User close"; $timer.Stop(); $timer.Dispose(); Close-App; $form.Close() })

$form.Add_FormClosing({
    param($sender, $e)
    if ($script:secondsRemaining -gt 0 -and (Test-AppRunning)) {
        $e.Cancel = $true
        [System.Windows.Forms.MessageBox]::Show("Please use the buttons.", "Cannot Close", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
    }
})

$timer.Start()
$form.ShowDialog()
$form.Dispose()
Write-Log "Script complete"
'@

# Write the script file
Set-Content -Path $ScriptPath -Value $ScriptContent -Force -Encoding UTF8

# Remove existing scheduled task if it exists
Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue

# Create the scheduled task to run at 4:55 PM daily
$Action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""
$Trigger = New-ScheduledTaskTrigger -Daily -At "4:55PM"
$Settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
$Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Settings $Settings -Principal $Principal -Force

Write-Output "Deployment complete."
Write-Output "Script installed to: $ScriptPath"
Write-Output "Scheduled task '$TaskName' created to run daily at 4:55 PM"
Write-Output ""
Write-Output "To test manually, run:"
Write-Output "  Start-ScheduledTask -TaskName '$TaskName'"
