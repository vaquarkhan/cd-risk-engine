# Demo script for DZone blog - Real-Time Risk Engine
# Run from dzone/ directory

$ErrorActionPreference = "Stop"

Write-Host "=== Fast Data Access Part 2: Risk Engine Demo ===" -ForegroundColor Cyan

# 1. Build Risk Engine
Write-Host "`n[1/4] Building Risk Engine..." -ForegroundColor Yellow
Set-Location "$PSScriptRoot\..\risk-engine"
mvn clean package -q
if ($LASTEXITCODE -ne 0) { exit 1 }

# 2. Start Risk Engine in background
Write-Host "`n[2/4] Starting Risk Engine on port 8080..." -ForegroundColor Yellow
$job = Start-Job -ScriptBlock {
    Set-Location $using:PSScriptRoot
    Set-Location "..\risk-engine"
    mvn spring-boot:run -q
}
Start-Sleep -Seconds 15

# 3. Ingest trades
Write-Host "`n[3/4] Ingesting sample trades..." -ForegroundColor Yellow
$trades = @(
    @{ tradeId="T001"; symbol="AAPL"; deskId="DESK_A"; notional=5000000; status="FILLED" },
    @{ tradeId="T002"; symbol="GOOG"; deskId="DESK_A"; notional=12000000; status="FILLED" },
    @{ tradeId="T003"; symbol="MSFT"; deskId="DESK_B"; notional=2500000; status="PARTIAL" }
)
foreach ($t in $trades) {
    $body = $t | ConvertTo-Json
    Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body $body -ContentType "application/json"
    Write-Host "  Posted: $($t.tradeId) - $($t.symbol) `$$($t.notional)"
}
Start-Sleep -Seconds 6

# 4. Run Spark Sync
Write-Host "`n[4/4] Running Spark Lakehouse Sync..." -ForegroundColor Yellow
Set-Location "$PSScriptRoot\..\spark-sync"
$hotPath = (Resolve-Path "..\risk-engine\data\hot_trades").Path
$warehouse = (Resolve-Path "..\data\warehouse").Path
New-Item -ItemType Directory -Force -Path "..\data\warehouse" | Out-Null

mvn -q exec:java "-Dexec.mainClass=com.hedgefund.risk.RiskLakehouseSync" "-Dexec.args=$hotPath $warehouse"
if ($LASTEXITCODE -ne 0) { 
    Stop-Job $job; Remove-Job $job
    exit 1 
}

# Cleanup
Stop-Job $job
Remove-Job $job

Write-Host "`n=== Demo Complete ===" -ForegroundColor Green
Write-Host "Check risk-engine console for CRITICAL alert on T002 (>`$10M)" -ForegroundColor Gray
