# Start Risk Engine only - for manual demo and screenshots
# Run in foreground. Use another terminal for ingest and spark-sync.

$root = Split-Path -Parent $PSScriptRoot
Write-Host "Starting Risk Engine on http://localhost:8080" -ForegroundColor Cyan
Write-Host "Press Ctrl+C to stop. Use scripts\ingest-trades.ps1 in another terminal." -ForegroundColor Gray
Write-Host ""
Push-Location "$root\risk-engine"
mvn spring-boot:run
Pop-Location
