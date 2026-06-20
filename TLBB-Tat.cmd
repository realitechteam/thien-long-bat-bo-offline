@echo off
chcp 65001 >nul
title Thien Long Bat Bo - Tat server
cd /d "%~dp0"
echo Dang tat game server (tai khoan & nhan vat van duoc luu)...
docker compose stop
echo Da tat. Hen gap lai!
timeout /t 3 >nul
