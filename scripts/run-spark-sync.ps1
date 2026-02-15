# Run Spark Lakehouse Sync - requires Risk Engine running with trades ingested
# Java 17: Spark needs --add-opens
$env:MAVEN_OPTS = "--add-opens=java.base/sun.nio.ch=ALL-UNNAMED --add-opens=java.base/java.lang=ALL-UNNAMED"
$root = Split-Path -Parent $PSScriptRoot
$hotPath = "$root\risk-engine\data\hot_trades"
$warehouse = "$root\data\warehouse"
New-Item -ItemType Directory -Force -Path $warehouse | Out-Null

Write-Host "Running Spark Sync (hot: $hotPath, warehouse: $warehouse)" -ForegroundColor Cyan
Push-Location "$root\spark-sync"
mvn exec:java "-Dexec.mainClass=com.hedgefund.risk.RiskLakehouseSync" "-Dexec.args=$hotPath $warehouse"
Pop-Location
