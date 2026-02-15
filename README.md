# Fast Data Access Part 2: Real-Time Risk Engine (The 2026 Stack)

Hot State + Cold History - Building a Real-Time Risk Engine for DZone.

## Architecture

- **Hot Path**: In-memory store (production: GemFire) - real-time risk alerts when trades exceed $10M
- **Cold Path**: Spark 3.5 + Iceberg - ACID MERGE (upsert) for immutable audit trail

See [architecture.md](architecture.md) for the Mermaid diagram.

## Prerequisites

- **Java 17**
- **Maven 3.8+**

## See Both UIs Running (Recommended for Screenshots)

```powershell
.\run-demo.bat
# or
.\scripts\run-demo.ps1
```

- **Risk Engine** opens in a new visible window and stays running
- **Dashboard** opens at http://localhost:8080 (auto-opens in browser)
- **Spark** runs with 90-second wait so you can open http://localhost:4040 (or 4041/4042) for Spark UI
- Both apps visible for screenshots

## One-Click E2E (Headless)

```powershell
.\run-e2e.bat
# or
.\scripts\run-all.ps1
```

Builds both → starts Risk Engine (background) → ingests trades → runs Spark sync → exits. Use for CI/automation.

---

## Manual Steps

### 1. Risk Engine (Hot Path)

```powershell
cd risk-engine
mvn spring-boot:run
```

- **Dashboard UI**: http://localhost:8080
- **API**: http://localhost:8080/api/trades
- **Health**: http://localhost:8080/actuator/health

### 2. Ingest Trades

Use the UI at http://localhost:8080 or:

```powershell
Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body '{"tradeId":"T001","symbol":"AAPL","deskId":"DESK_A","notional":5000000,"status":"FILLED"}' -ContentType "application/json"
Invoke-RestMethod -Uri "http://localhost:8080/api/trades" -Method Post -Body '{"tradeId":"T002","symbol":"GOOG","deskId":"DESK_A","notional":12000000,"status":"FILLED"}' -ContentType "application/json"
```

**Risk breach**: T002 with $12M triggers CRITICAL alert (>&$10M FILLED).

### 3. Spark Sync (Cold Path)

Wait ~5–8 seconds for CSV export, then:

```powershell
# Java 17: set MAVEN_OPTS (or use scripts\run-spark-sync.ps1)
$env:MAVEN_OPTS = "--add-opens=java.base/sun.nio.ch=ALL-UNNAMED --add-opens=java.base/java.lang=ALL-UNNAMED"
cd spark-sync
mvn exec:java -Dexec.mainClass="com.hedgefund.risk.RiskLakehouseSync"
```

- **Spark UI**: http://localhost:4040 (while job runs)
- Job waits 90 seconds for screenshot capture (add `quick` as 3rd arg to skip)

---

## Project Structure

```
dzone/
├── risk-engine/          # Spring Boot 2.7
│   ├── domain/Trade.java
│   ├── service/RiskMonitorService.java
│   ├── web/TradeController.java, AlertController.java
│   └── static/index.html   # Dashboard UI
├── spark-sync/            # Spark 3.5 + Iceberg
│   └── RiskLakehouseSync.scala
├── scripts/
│   ├── run-all.ps1        # Full E2E
│   ├── ingest-trades.ps1
│   └── run-spark-sync.ps1
├── run-e2e.bat            # One-click launcher
├── VALIDATION.md          # Validation guide
└── architecture.md
```

## Validation & Screenshots

See [VALIDATION.md](VALIDATION.md) for step-by-step validation and screenshot checklist.

## Production Notes

- **GemFire**: Add `spring-geode-starter` for VMware GemFire. See `pom-production-gemfire.xml`.
- **Iceberg**: Point warehouse to `s3a://finance-data-lake/warehouse` for production.
- **Time Travel**: `SELECT * FROM risk_lake.compliance.trade_history TIMESTAMP AS OF '2026-02-13 10:42:00';`
