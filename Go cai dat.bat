@echo off
cd /d "%~dp0"
title Go cai dat Tro ly AI loa Phicomm R1
mode con: cols=80 lines=34
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0go.ps1"
echo.
echo  Bam phim bat ky de dong cua so nay...
pause >nul
