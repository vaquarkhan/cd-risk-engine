# Start Risk Engine - run in background or foreground
Write-Host "Starting Risk Engine on http://localhost:8080" -ForegroundColor Cyan
Set-Location "$PSScriptRoot\..\risk-engine"
mvn spring-boot:run
