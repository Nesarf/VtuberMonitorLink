$ErrorActionPreference = 'Stop'
$taskName   = 'DSH-Vtuber-Daily-Sweep'
$scriptPath = 'E:\~Sayori~Sleeping~\vtuber-monitor\daily-sweep.ps1'
$pwshExe    = 'C:\Program Files\PowerShell\7\pwsh.exe'

if (-not (Test-Path $pwshExe)) { throw ('pwsh 7 未找到: ' + $pwshExe) }

$action    = New-ScheduledTaskAction -Execute $pwshExe -Argument ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $scriptPath + '"')
$trigger   = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Tuesday -At '23:30'
$principal = New-ScheduledTaskPrincipal -UserId ($env:USERDOMAIN + '\' + $env:USERNAME) -LogonType Interactive -RunLevel Limited

# 加固：错过启动时间（开机后）尽快补跑 + 失败自动重试 + 电池也运行 + 限时 2 小时
$settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable `
                -RestartCount 2 -RestartInterval (New-TimeSpan -Minutes 5) `
                -ExecutionTimeLimit (New-TimeSpan -Hours 2) `
                -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings `
    -Description 'Weekly Tue 23:30 VTuber intel sweep (pwsh 7 + dsh headless) -> E:\~Sayori~Sleeping~\vtuber-monitor' -Force

$t  = Get-ScheduledTask -TaskName $taskName
$ti = Get-ScheduledTaskInfo -TaskName $taskName
Write-Host ('[OK] Task: ' + $t.TaskName + ' | State: ' + $t.State)
Write-Host ('[OK] Exec: ' + $t.Actions[0].Execute)
Write-Host ('[OK] StartWhenAvailable: ' + $t.Settings.StartWhenAvailable + ' | RestartCount: ' + $t.Settings.RestartCount + ' | Limit: ' + $t.Settings.ExecutionTimeLimit)
Write-Host ('[OK] Next run: ' + $ti.NextRunTime)
