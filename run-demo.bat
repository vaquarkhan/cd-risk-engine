@echo off
REM Demo mode: Risk Engine in visible window + Spark with 90s UI time
REM So you can see BOTH apps running and open both UIs
REM Requires: Java 17, Maven 3.8+

cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File ".\scripts\run-demo.ps1"
pause
