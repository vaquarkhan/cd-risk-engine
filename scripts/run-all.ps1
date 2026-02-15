# Run Risk Engine + Ingest Trades + Spark Sync - for local demo and screenshots
# Prerequisites: Java 17, Maven 3.8+

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Real-Time Risk Engine - Local Demo" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Build
Write-Host "[1/5] Building Risk Engine..." -ForegroundColor Yellow
Push-Location "$root\risk-engine"
mvn clean package -DskipTests -q
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
Pop-Location

Write-Host "[2/5] Building Spark Sync..." -ForegroundColor Yellow
Push-Location "$root\spark-sync"
mvn clean package -DskipTests -q
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
Pop-Location

# 2. Start Risk Engine in background
Write-Host "[3/5] Starting Risk Engine on http://localhost:8080..." -ForegroundColor Yellow
$job = Start-Job -ScriptBlock {
    Set-Location $using:root
    Push-Location risk-engine
    mvn spring-boot:run -q
    Pop-Location
}

# Wait for app to be ready (up to 60s)
$ready = $false
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 2
    try {
        $r = Invoke-WebRequest -Uri "http://localhost:8080/actuator/health" -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        if ($r.StatusCode -eq 200) { $ready = $true; break }
    } catch {}
    Write-Host "  Waiting for Risk Engine... ($($i*2)s)" -ForegroundColor Gray
}
if (-not $ready) {
    Write-Host "ERROR: Risk Engine did not start in time. Check risk-engine logs." -ForegroundColor Red
    Stop-Job $job; Remove-Job $job
    exit 1
}
Write-Host "  Risk Engine ready." -ForegroundColor Green

# 3. Ingest trades
Write-Host "[4/5] Ingesting sample trades..." -ForegroundColor Yellow
$trades = @(
    '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"NEW"}',
    '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"FILLED"}',
    '{"tradeId":"T002","symbol":"GOOG","deskId":"DESK_A","notional":12000000,"status":"FILLED"}',
    '{"tradeId":"T003","symbol":"MSFT","deskId":"DESK_B","notional":2500000,"status":"PARTIAL"}'
)
foreach ($t in $trades) {
    Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body $t -ContentType "application/json" | Out-Null
    Write-Host "  Posted: $t" -ForegroundColor Gray
}
Write-Host "  Waiting 8s for CSV export..." -ForegroundColor Gray
Start-Sleep -Seconds 8

# 4. Run Spark Sync (Java 17: Spark needs --add-opens)
$env:MAVEN_OPTS = "--add-opens=java.base/sun.nio.ch=ALL-UNNAMED --add-opens=java.base/java.lang=ALL-UNNAMED"
Write-Host "[5/5] Running Spark Lakehouse Sync..." -ForegroundColor Yellow
$hotPath = "$root\risk-engine\data\hot_trades"
New-Item -ItemType Directory -Force -Path $hotPath | Out-Null
$warehouse = "$root\data\warehouse"
New-Item -ItemType Directory -Force -Path $warehouse | Out-Null

Push-Location "$root\spark-sync"
mvn -q exec:java "-Dexec.mainClass=com.hedgefund.risk.RiskLakehouseSync" "-Dexec.args=$hotPath $warehouse quick"
$sparkExit = $LASTEXITCODE
Pop-Location

# Cleanup
Stop-Job $job -ErrorAction SilentlyContinue
Remove-Job $job -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  Demo Complete" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "Check Risk Engine console for CRITICAL alert on T002 (>`$10M)" -ForegroundColor Gray
Write-Host "Screenshots: risk-breach-alert.png, iceberg-merge-result.png" -ForegroundColor Gray
Write-Host ""

exit $sparkExit
