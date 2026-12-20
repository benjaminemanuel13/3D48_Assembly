$ErrorActionPreference = 'Stop'

$cspect = 'C:\Next\CSpect\CSpect.exe'
$port = 11000

function Test-DebugPort {
    $listeners = [System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners()
    return [bool]($listeners | Where-Object { $_.Port -eq $port })
}

if (Test-DebugPort) {
    throw "Port $port is already in use. Close the other debugger or CSpect instance before starting."
}

$process = Start-Process -FilePath $cspect -WorkingDirectory (Split-Path $cspect) `
    -ArgumentList '-w3', '-zxnext', '-exit', '-brk', '-debug', '-analytics' -PassThru

$deadline = (Get-Date).AddSeconds(30)
while ((Get-Date) -lt $deadline) {
    $process.Refresh()
    if ($process.HasExited) {
        throw "CSpect exited before its debugger was ready (exit code $($process.ExitCode))."
    }
    $listener = Get-NetTCPConnection -OwningProcess $process.Id -State Listen -ErrorAction SilentlyContinue |
        Where-Object { $_.LocalPort -eq $port }
    if ($listener) {
        Write-Host "CSpect (PID $($process.Id)) debugger is listening on port $port."
        exit 0
    }
    Start-Sleep -Milliseconds 250
}

Stop-Process -Id $process.Id -ErrorAction Stop
throw "CSpect did not open debugger port $port within 30 seconds."
