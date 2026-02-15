# Ingest trades for screenshot/demo
# Run with Risk Engine already started

$base = "http://localhost:8080/api/trades"

# Normal trades
Invoke-RestMethod -Uri $base -Method Post -Body '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"NEW"}' -ContentType "application/json"
Invoke-RestMethod -Uri $base -Method Post -Body '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"FILLED"}' -ContentType "application/json"
Invoke-RestMethod -Uri $base -Method Post -Body '{"tradeId":"T002","symbol":"GOOG","deskId":"DESK_A","notional":12000000,"status":"FILLED"}' -ContentType "application/json"
Invoke-RestMethod -Uri $base -Method Post -Body '{"tradeId":"T003","symbol":"MSFT","deskId":"DESK_B","notional":2500000,"status":"PARTIAL"}' -ContentType "application/json"

Write-Host "Trades ingested. Check console for CRITICAL alert on T002."
