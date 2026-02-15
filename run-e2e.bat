@echo off
REM One-click E2E: Risk Engine + Ingest + Spark Sync
REM Requires: Java 17, Maven 3.8+

cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File ".\scripts\run-all.ps1"
pause
