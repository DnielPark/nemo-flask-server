Write-Host "================================"
Write-Host "  files.semonara.com - 서비스"
Write-Host "================================"
Write-Host ""

$python = "C:\Users\admin\AppData\Local\Programs\Python\Python312\python.exe"
$cloudflare = "C:\WINDOWS\system32\cloudflared.exe"
$logDir = "E:\project\logs"
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }

$dateStr = Get-Date -Format "yyyyMMdd"
$flaskOn = $false
$cfOn = $false

# 체크
$netLines = netstat -ano | Select-String ":5050 " | Select-String "LISTENING"
if ($netLines) { $flaskOn = $true }

$cfProc = Get-Process cloudflared -ErrorAction SilentlyContinue
if ($cfProc) { $cfOn = $true }

# 종료
if ($flaskOn) {
    Write-Host "[*] Flask 5050 종료 중..."
    foreach ($line in $netLines) {
        if ($line -match '(\d+)$') {
            $procId = $matches[1]
            Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
            Write-Host "    PID $procId 종료"
        }
    }
    Start-Sleep -Seconds 3
}
if ($cfOn) {
    Write-Host "[*] Cloudflare Tunnel 종료 중..."
    Stop-Process -Name cloudflared -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
}

Write-Host ""
if ($flaskOn -or $cfOn) {
    Write-Host ">> 재시작 중..."
} else {
    Write-Host ">> 시작 중..."
}
Write-Host ""

# Flask 시작
Write-Host "[1/2] Flask 서버 (5050) 시작..."
$flaskLog = "$logDir\flask_$dateStr.log"
Start-Process powershell -ArgumentList @(
    "-NoExit"
    "-Command"
    "& '$python' 'E:\project\file_server_external.py' *>&1 | Tee-Object -FilePath '$flaskLog'"
) -WindowStyle Normal
Start-Sleep -Seconds 3

# Cloudflare 시작
Write-Host "[2/2] Cloudflare Tunnel 시작..."
$cfLog = "$logDir\cloudflare_$dateStr.log"
Start-Process powershell -ArgumentList @(
    "-NoExit"
    "-Command"
    "& '$cloudflare' tunnel run a25968d2-4913-4154-b41b-70f3b1b52946 *>&1 | Tee-Object -FilePath '$cfLog'"
) -WindowStyle Normal

Write-Host ""
Write-Host "================================"
Write-Host "  시작 완료!"
Write-Host "  Flask :5050 / Cloudflare Tunnel"
Write-Host "  https://files.semonara.com"
Write-Host "  로그: $logDir"
Write-Host "================================"
Write-Host ""
Read-Host "Enter 키를 누르면 종료"
