# Validation Guide

## 1. Risk Engine (Hot Path)

### Start
```powershell
cd risk-engine
mvn spring-boot:run
```

### Validate
| Check | URL / Action |
|-------|---------------|
| **Dashboard UI** | http://localhost:8080 |
| **Health** | http://localhost:8080/actuator/health |
| **Trades API** | http://localhost:8080/api/trades |
| **Alerts API** | http://localhost:8080/api/alerts |

### Test Risk Breach
1. Open http://localhost:8080
2. Add trade: Trade ID `T002`, Symbol `GOOG`, Desk `DESK_A`, Notional `12000000`, Status `FILLED`
3. Click "Add Trade"
4. **Expected:** Red alert appears in "Risk Alerts" section (>&$10M)

---

## 2. Spark Sync (Cold Path)

### Prerequisites
- Risk Engine running with at least one trade
- Wait ~5 seconds for CSV export to `risk-engine/data/hot_trades/trades.csv`

### Run
```powershell
# Java 17: Spark needs --add-opens (set in run-all.ps1 / run-spark-sync.ps1)
$env:MAVEN_OPTS = "--add-opens=java.base/sun.nio.ch=ALL-UNNAMED --add-opens=java.base/java.lang=ALL-UNNAMED"
cd spark-sync
mvn exec:java -Dexec.mainClass="com.hedgefund.risk.RiskLakehouseSync"
```

### Spark UI
| URL | Description |
|-----|-------------|
| **http://localhost:4040** | Spark Application UI |
| **http://localhost:4041** | Spark UI fallback if 4040 is in use |
| **http://localhost:4042** | Spark UI fallback if 4040-4041 are in use |

**Where to see the DAG (job stages):**
- **Jobs** tab: Click a completed job (e.g. "csv" or "MERGE") to see its DAG
- **Stages** tab: Shows stages with dependency graph (this is the DAG view)
- **Executors** tab: Shows worker resources only - NOT the job DAG

**Note:** Spark UI is available **while the job is running**. The actual stage names (e.g. "csv", "WholeStageCodegen", "Exchange") differ from our conceptual diagram but represent the same flow: read source, MERGE plan, write, commit.

### Demo Mode (See Both UIs)

Use `.\run-demo.bat` or `.\scripts\run-demo.ps1` to:
- Start Risk Engine in a **visible new window**
- Auto-open dashboard at http://localhost:8080
- Spark UI opens automatically after ~25s
- **15 seconds** to open Spark UI before the job runs (terminal prints the URL)
- **60 seconds** after job completes to capture Jobs tab and DAG

### Windows: NativeIO Error

If Spark fails with `UnsatisfiedLinkError: NativeIO$Windows.access0`, run:
```powershell
.\scripts\setup-winutils.ps1
```
Then restart your terminal. The sync job waits 90 seconds so you can capture screenshots. Open http://localhost:4040 in your browser during that window.

### Expected Output
```
✅ Intraday Risk Lakehouse synced with N trades.

+-------+-----+------+--------+------+----------+
|tradeId|symbol|deskId|notional|status| timestamp|
+-------+-----+------+--------+------+----------+
|   T001| AAPL|DESK_A| 5.0E6  |FILLED| ...      |
|   T002| GOOG|DESK_A| 1.2E7  |FILLED| ...      |
+-------+-----+------+--------+------+----------+

============================================================
Spark UI: http://localhost:4040
Open in browser to view jobs, stages, and executors.
Waiting 90 seconds for screenshot capture (Ctrl+C to exit early)...
============================================================
```

---

## 3. Full Validation Flow

```powershell
# Terminal 1: Start Risk Engine
cd risk-engine
mvn spring-boot:run

# Terminal 2: After Risk Engine is up...
# Add trades via UI (http://localhost:8080) or:
Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"FILLED"}' -ContentType "application/json"
Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body '{"tradeId":"T002","symbol":"GOOG","deskId":"DESK_A","notional":12000000,"status":"FILLED"}' -ContentType "application/json"

# Wait 5-8 seconds for export, then run Spark Sync
cd spark-sync
mvn exec:java -Dexec.mainClass="com.hedgefund.risk.RiskLakehouseSync"

# Immediately open: http://localhost:4040 (Spark UI)
```

---
