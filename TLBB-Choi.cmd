@echo off
chcp 65001 >nul
title Thien Long Bat Bo 0.26 - Khoi dong va Choi
cd /d "%~dp0"

echo ============================================================
echo   THIEN LONG BAT BO 0.26 (FPT 2009) - Choi offline
echo ============================================================

echo.
echo [1/5] Kiem tra Docker...
docker info >nul 2>&1
if errorlevel 1 (
  echo     Docker chua chay - dang mo Docker Desktop, vui long cho...
  start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
  :waitdocker
  timeout /t 5 >nul
  docker info >nul 2>&1
  if errorlevel 1 goto waitdocker
)
echo     Docker OK.

echo.
echo [2/5] Khoi dong game server (tu dong tai image lan dau ~370MB)...
docker compose up -d
if errorlevel 1 (
  echo     [Loi] Khong khoi dong duoc container. Xem: docker compose logs
  pause
  exit /b 1
)

echo.
echo [3/5] Kiem tra client game...
if not exist "client\Bin\Game.exe" (
  echo     Chua co client - dang tai ve ~1.2GB ^(chi lan dau^)...
  powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\get-client.ps1"
  if not exist "client\Bin\Game.exe" (
    echo     [Loi] Tai/giai nen client that bai. Xem scripts\get-client.ps1
    pause
    exit /b 1
  )
)
echo     Client OK.

echo.
echo [4/5] Cho server san sang ^(lan dau co the mat ~90 giay^)...
powershell -NoProfile -Command "$ok=$false; for($i=0;$i -lt 80;$i++){ if((Test-NetConnection 127.0.0.1 -Port 3731 -WarningAction SilentlyContinue).TcpTestSucceeded){$ok=$true;break}; Start-Sleep 3 }; if($ok){Write-Host '    Server da san sang!'}else{Write-Host '    [Canh bao] Server chua san sang - thu lai hoac xem log.'}"

echo.
echo [5/5] Khoi dong client...
cd "client\Bin"
start "" Game.exe -fl
echo.
echo ============================================================
echo   Da bat client! Go ten tai khoan + mat khau bat ky de vao
echo   ^(tai khoan tu duoc tao - vi du: makute / 1^).
echo   Chon server "Thien Long ngay ay" roi bam Dang nhap.
echo ============================================================
timeout /t 6 >nul
