# Demo mode: Risk Engine + Spark in VISIBLE windows so you can see both UIs
# Risk Engine opens in a new window and STAYS running. Spark runs here with 90s UI time.
# Prerequisites: Java 17, Maven 3.8+
# Windows: Run .\scripts\setup-winutils.ps1 once if Spark fails with NativeIO error

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

# Use winutils if installed (fixes Spark on Windows)
if (Test-Path "$env:USERPROFILE\hadoop\bin\winutils.exe") {
    $env:HADOOP_HOME = "$env:USERPROFILE\hadoop"
    $env:PATH = "$env:HADOOP_HOME\bin;$env:PATH"
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Demo Mode - See Both UIs Running" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Build
Write-Host "[1/6] Building Risk Engine..." -ForegroundColor Yellow
Push-Location "$root\risk-engine"
mvn clean package -DskipTests -q
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
Pop-Location

Write-Host "[2/6] Building Spark Sync..." -ForegroundColor Yellow
Push-Location "$root\spark-sync"
mvn clean package -DskipTests -q
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
Pop-Location

# 2. Start Risk Engine in a NEW VISIBLE window (so you see it running)
Write-Host "[3/6] Starting Risk Engine in new window..." -ForegroundColor Yellow
$riskEngineScript = @"
Set-Location '$root\risk-engine'
Write-Host 'Risk Engine starting on http://localhost:8080' -ForegroundColor Green
Write-Host 'Close this window to stop the app.' -ForegroundColor Gray
mvn spring-boot:run
"@
$riskEngineScript | Out-File -FilePath "$env:TEMP\run-risk-engine.ps1" -Encoding utf8
Start-Process powershell -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-File", "$env:TEMP\run-risk-engine.ps1"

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
    Write-Host "ERROR: Risk Engine did not start in time. Check the Risk Engine window." -ForegroundColor Red
    exit 1
}
Write-Host "  Risk Engine ready." -ForegroundColor Green

# 3. Ingest trades
Write-Host "[4/6] Ingesting sample trades..." -ForegroundColor Yellow
$trades = @(
    '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"NEW"}',
    '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"FILLED"}',
    '{"tradeId":"T002","symbol":"GOOG","deskId":"DESK_A","notional":12000000,"status":"FILLED"}',
    '{"tradeId":"T003","symbol":"MSFT","deskId":"DESK_B","notional":2500000,"status":"PARTIAL"}'
)
foreach ($t in $trades) {
    Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body $t -ContentType "application/json" | Out-Null
}
Write-Host "  Waiting 8s for CSV export..." -ForegroundColor Gray
Start-Sleep -Seconds 8

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  OPEN IN BROWSER:" -ForegroundColor Green
Write-Host "  Risk Engine Dashboard: http://localhost:8080" -ForegroundColor White
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
# Open dashboard in default browser
Start-Process "http://localhost:8080"

# Open Spark UI in 25s (after Spark starts) - for screenshot capture
Start-Job -ScriptBlock { Start-Sleep 25; Start-Process "http://localhost:4040" -ErrorAction SilentlyContinue } | Out-Null

# 4. Run Spark Sync (15s to open UI before job, then 60s after job for capture)
$env:MAVEN_OPTS = "--add-opens=java.base/sun.nio.ch=ALL-UNNAMED --add-opens=java.base/java.lang=ALL-UNNAMED"
$hotPath = "$root\risk-engine\data\hot_trades"
$warehouse = "$root\data\warehouse"
New-Item -ItemType Directory -Force -Path $hotPath | Out-Null
New-Item -ItemType Directory -Force -Path $warehouse | Out-Null

Write-Host "[5/6] Running Spark Sync (stays up 90s for screenshots)..." -ForegroundColor Yellow
Write-Host "  Spark UI: http://localhost:4040 (check output for 4041/4042/4043/4044 if ports busy)" -ForegroundColor Gray
Write-Host ""

Push-Location "$root\spark-sync"
mvn exec:java "-Dexec.mainClass=com.hedgefund.risk.RiskLakehouseSync" "-Dexec.args=$hotPath $warehouse"
Pop-Location

Write-Host ""
Write-Host "[6/6] Spark sync complete. Risk Engine still running in its window." -ForegroundColor Green
Write-Host "  Dashboard: http://localhost:8080" -ForegroundColor Gray
Write-Host "  Close the Risk Engine window to stop it." -ForegroundColor Gray
Write-Host ""
