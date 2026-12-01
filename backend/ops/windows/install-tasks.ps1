<#
.SYNOPSIS
    Registers the Reading Racoon background services to start with Windows (D-036).

.DESCRIPTION
    Creates Scheduled Tasks that start at boot, whether or not anyone is
    signed in, run as SYSTEM, and restart if they stop:
      ReadingRacoon-Queue      php artisan queue:work (server replay, AI reports)
      ReadingRacoon-Scheduler  php artisan schedule:work (02:30 backup, pruning, heartbeat)
      ReadingRacoon-Ollama     ollama serve (the local model that writes the teacher reports),
                               reading the models this Windows user pulled. Skipped if Ollama
                               isn't installed.
    Apache, PostgreSQL and cloudflared run as their own Windows services.
    Run it from an admin PowerShell opened by the same Windows user who installed Ollama,
    so the default -Ollama and -Models paths point at that user's copy.

    Run from an ADMINISTRATOR PowerShell. Read it first; it changes nothing
    else. Safe to run again: it first stops the old tasks and any worker or
    scheduler loops still running, so there is always exactly one of each.
    Remove with: -Uninstall

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install-tasks.ps1
#>
param(
    [string]$Php = "C:\xampp\php\php.exe",
    [string]$Ollama = "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe",
    [string]$Models = "$env:USERPROFILE\.ollama\models",
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$runner = Join-Path $PSScriptRoot "run-forever.ps1"
$tasks = @{
    "ReadingRacoon-Queue"     = "queue:work --tries=5 --max-time=3600 --sleep=3"
    "ReadingRacoon-Scheduler" = "schedule:work"
}

# Stops every run-forever.ps1 loop for one artisan command, and the php it
# started. Removing a scheduled task does NOT stop what it launched, so before
# this, running the installer again left the old worker and scheduler going
# next to the new ones (three of each after three runs, 2026-11-20).
function Stop-Runners([string]$artisanCommand) {
    $verb = ($artisanCommand -split " ")[0]
    $runners = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $_.CommandLine -like "*run-forever.ps1*" -and $_.CommandLine -like "*$verb*" }
    foreach ($r in $runners) {
        Get-CimInstance Win32_Process -Filter "ParentProcessId=$($r.ProcessId)" |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        Stop-Process -Id $r.ProcessId -Force -ErrorAction SilentlyContinue
    }
    if ($runners) { Write-Host "Stopped $(@($runners).Count) running $verb loop(s)" }
}

foreach ($task in $tasks.GetEnumerator()) {
    if (Get-ScheduledTask -TaskName $task.Key -ErrorAction SilentlyContinue) {
        Stop-ScheduledTask -TaskName $task.Key -ErrorAction SilentlyContinue
        Unregister-ScheduledTask -TaskName $task.Key -Confirm:$false
    }
    Stop-Runners $task.Value
    if ($Uninstall) { Write-Host "Removed $($task.Key)"; continue }

    $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument (
        "-NoProfile -ExecutionPolicy Bypass -File `"$runner`" -Command `"$($task.Value)`" -Php `"$Php`"")
    $trigger = New-ScheduledTaskTrigger -AtStartup
    # Never stopped for running long, restarted if the runner itself dies, and
    # kept running on battery (a laptop on battery during a power cut is the point).
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) `
        -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) `
        -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName $task.Key -Action $action -Trigger $trigger -Settings $settings `
        -Principal $principal -Description "Reading Racoon: php artisan $($task.Value)" | Out-Null
    Start-ScheduledTask -TaskName $task.Key
    Write-Host "Registered and started $($task.Key)"
}

# Ollama: the tray app only starts its server after someone logs in, and a server started by hand
# dies with its window. To check by hand: curl http://127.0.0.1:11434/api/version
$name = "ReadingRacoon-Ollama"
if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) {
    Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $name -Confirm:$false
}
# Free port 11434 for the task's server (the tray app, "ollama app.exe", keeps running).
Get-Process -Name "ollama" -ErrorAction SilentlyContinue | Stop-Process -Force
if ($Uninstall) {
    Write-Host "Removed $name"
} elseif (-not (Test-Path $Ollama)) {
    Write-Host "Skipped $name ($Ollama not found)"
} else {
    $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument (
        "-NoProfile -WindowStyle Hidden -Command `"`$env:OLLAMA_MODELS='$Models'; & '$Ollama' serve; exit `$LASTEXITCODE`"")
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) `
        -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) `
        -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName $name -Action $action -Trigger (New-ScheduledTaskTrigger -AtStartup) `
        -Settings $settings -Principal $principal -Description "Reading Racoon: ollama serve" | Out-Null
    Start-ScheduledTask -TaskName $name
    Write-Host "Registered and started $name"
}
