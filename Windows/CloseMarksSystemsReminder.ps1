# CloseMarksSystemsReminder.ps1
# Schedule this to run at 4:55 PM EST via Task Scheduler
# Reminds users to close MarksSystem ERP and force-closes after countdown

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Configuration
$AppName = "MarkSystems"  # Process name to look for (without .exe)
$AppDisplayName = "MarkSystems"  # Friendly name for display
$CountdownMinutes = 5
$ExtensionMinutes = 5
$MaxExtensions = 3  # Maximum number of extensions allowed

# Logging
$LogFile = "$env:TEMP\closemarkssystems.log"
function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$timestamp - $Message" | Out-File -FilePath $LogFile -Append
}

# Check if the application is running
function Test-AppRunning {
    $process = Get-Process -Name $AppName -ErrorAction SilentlyContinue
    return $null -ne $process
}

# Force close the application
function Close-App {
    Write-Log "Attempting to close $AppName"
    $processes = Get-Process -Name $AppName -ErrorAction SilentlyContinue
    if ($processes) {
        foreach ($proc in $processes) {
            try {
                $proc.CloseMainWindow() | Out-Null
                Start-Sleep -Seconds 2
                if (!$proc.HasExited) {
                    Write-Log "Graceful close failed, force killing PID $($proc.Id)"
                    $proc | Stop-Process -Force
                }
            } catch {
                Write-Log "Error closing process: $_"
            }
        }
    }
    Write-Log "Close attempt complete"
}

# Show Windows toast notification
function Show-Notification {
    param([string]$Title, [string]$Message)
    
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
    
    $template = @"
<toast>
    <visual>
        <binding template="ToastText02">
            <text id="1">$Title</text>
            <text id="2">$Message</text>
        </binding>
    </visual>
    <audio src="ms-winsoundevent:Notification.Default"/>
</toast>
"@
    
    try {
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml($template)
        $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("MarkSystems EOD Reminder").Show($toast)
    } catch {
        # Fallback to balloon tip if toast fails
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

# Exit if app is not running
if (-not (Test-AppRunning)) {
    Write-Log "App not running, exiting"
    exit 0
}

Write-Log "Starting EOD reminder - $AppName is running"

# Track extensions
$script:extensionsUsed = 0

# Create the countdown form
$form = New-Object System.Windows.Forms.Form
$form.Text = "End of Day Reminder"
$form.Size = New-Object System.Drawing.Size(450, 220)
$form.StartPosition = "CenterScreen"
$form.TopMost = $true
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.BackColor = [System.Drawing.Color]::White

# Warning icon
$iconLabel = New-Object System.Windows.Forms.Label
$iconLabel.Text = [char]::ConvertFromUtf32(0x26A0)
$iconLabel.Font = New-Object System.Drawing.Font("Segoe UI", 28)
$iconLabel.Location = New-Object System.Drawing.Point(20, 20)
$iconLabel.Size = New-Object System.Drawing.Size(60, 60)
$form.Controls.Add($iconLabel)

# Message label
$messageLabel = New-Object System.Windows.Forms.Label
$messageLabel.Text = "Please close $AppDisplayName before leaving.`nThe application will be closed automatically when the timer expires."
$messageLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$messageLabel.Location = New-Object System.Drawing.Point(85, 25)
$messageLabel.Size = New-Object System.Drawing.Size(340, 50)
$form.Controls.Add($messageLabel)

# Countdown label
$countdownLabel = New-Object System.Windows.Forms.Label
$countdownLabel.Text = "Time remaining: 5:00"
$countdownLabel.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$countdownLabel.ForeColor = [System.Drawing.Color]::DarkRed
$countdownLabel.Location = New-Object System.Drawing.Point(85, 80)
$countdownLabel.Size = New-Object System.Drawing.Size(300, 30)
$form.Controls.Add($countdownLabel)

# Need More Time button
$extendButton = New-Object System.Windows.Forms.Button
$extendButton.Text = "Need More Time (+5 min)"
$extendButton.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$extendButton.Size = New-Object System.Drawing.Size(180, 35)
$extendButton.Location = New-Object System.Drawing.Point(50, 130)
$extendButton.BackColor = [System.Drawing.Color]::LightBlue
$form.Controls.Add($extendButton)

# Close Now button
$closeNowButton = New-Object System.Windows.Forms.Button
$closeNowButton.Text = "Close App Now"
$closeNowButton.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$closeNowButton.Size = New-Object System.Drawing.Size(140, 35)
$closeNowButton.Location = New-Object System.Drawing.Point(250, 130)
$closeNowButton.BackColor = [System.Drawing.Color]::LightCoral
$form.Controls.Add($closeNowButton)

# Timer setup
$script:secondsRemaining = $CountdownMinutes * 60
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000

# Function to update extend button text
function Update-ExtendButton {
    $extensionsLeft = $MaxExtensions - $script:extensionsUsed
    if ($extensionsLeft -gt 0) {
        $extendButton.Text = "Need More Time ($extensionsLeft left)"
        $extendButton.Enabled = $true
    } else {
        $extendButton.Text = "No Extensions Left"
        $extendButton.Enabled = $false
    }
}

Update-ExtendButton

$timer.Add_Tick({
    $script:secondsRemaining--

    # Check if app was closed manually
    if (-not (Test-AppRunning)) {
        Write-Log "App was closed manually"
        $timer.Stop()
        $timer.Dispose()
        $form.Close()
        return
    }

    $minutes = [math]::Floor($script:secondsRemaining / 60)
    $seconds = $script:secondsRemaining % 60
    $countdownLabel.Text = "Time remaining: {0}:{1:D2}" -f $minutes, $seconds

    # Change color as time runs low
    if ($script:secondsRemaining -le 60) {
        $countdownLabel.ForeColor = [System.Drawing.Color]::Red
    } elseif ($script:secondsRemaining -le 120) {
        $countdownLabel.ForeColor = [System.Drawing.Color]::OrangeRed
    }

    if ($script:secondsRemaining -le 0) {
        Write-Log "Timer expired, force closing app"
        $timer.Stop()
        $timer.Dispose()
        Close-App
        Show-Notification -Title "End of Day" -Message "$AppDisplayName was closed automatically. Please save your work before end of day."
        $form.Close()
    }
})

# Button click handlers
$extendButton.Add_Click({
    if ($script:extensionsUsed -lt $MaxExtensions) {
        $script:extensionsUsed++
        $script:secondsRemaining += ($ExtensionMinutes * 60)
        $countdownLabel.ForeColor = [System.Drawing.Color]::DarkRed
        $minutes = [math]::Floor($script:secondsRemaining / 60)
        $seconds = $script:secondsRemaining % 60
        $countdownLabel.Text = "Time remaining: {0}:{1:D2}" -f $minutes, $seconds
        Write-Log "Extension granted ($($script:extensionsUsed)/$MaxExtensions)"
        Update-ExtendButton
    }
})

$closeNowButton.Add_Click({
    Write-Log "User requested immediate close"
    $timer.Stop()
    $timer.Dispose()
    Close-App
    $form.Close()
})

# Handle form closing (X button)
$form.Add_FormClosing({
    param($sender, $e)
    # Prevent closing with X button - they must use the buttons
    if ($script:secondsRemaining -gt 0 -and (Test-AppRunning)) {
        $e.Cancel = $true
        [System.Windows.Forms.MessageBox]::Show(
            "Please use the buttons to respond. You cannot dismiss this reminder while $AppDisplayName is running.",
            "Cannot Close",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        )
    }
})

# Start timer and show form
$timer.Start()
$form.ShowDialog()

# Cleanup
$form.Dispose()

Write-Log "Script complete"
