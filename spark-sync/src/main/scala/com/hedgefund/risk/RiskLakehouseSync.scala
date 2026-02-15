package com.hedgefund.risk

import org.apache.spark.sql.SparkSession

/**
 * Cold Path: Spark 3.5 + Iceberg Upserts
 * In Part 1, we just appended data. In the real world, trades update.
 * A trade starts as NEW, becomes PARTIAL, and finally FILLED.
 * We use MERGE (Upsert) - Apache Iceberg supports ACID transactions.
 *
 * PRODUCTION: Use GemFire Connector to read directly from /Trades region:
 *   .format("io.pivotal.gemfire.spark.connector")
 *   .option("region", "Trades")
 *   .load()
 */
object RiskLakehouseSync {

  def main(args: Array[String]): Unit = {
    val hotDataPath = if (args.nonEmpty) args(0) else "./data/hot_trades"
    val warehousePath = if (args.length > 1) args(1) else "./data/warehouse"
    // file:/// with forward slashes - required for Iceberg/Hadoop on Windows
    val warehouseUri = "file:///" + new java.io.File(warehousePath).getAbsolutePath.replace("\\", "/")

    val spark = SparkSession.builder()
      .appName("IntradayRiskSync")
      .config("spark.sql.extensions", "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
      .config("spark.sql.catalog.risk_lake", "org.apache.iceberg.spark.SparkCatalog")
      .config("spark.sql.catalog.risk_lake.type", "hadoop")
      .config("spark.sql.catalog.risk_lake.warehouse", warehouseUri)
      .master("local[*]")
      .getOrCreate()

    // Give user time to open Spark UI BEFORE job runs (for screenshot capture)
    val uiUrl = spark.sparkContext.uiWebUrl.getOrElse("http://localhost:4040")
    println("")
    println("=" * 60)
    println("SPARK UI READY - OPEN NOW:")
    println("  " + uiUrl)
    println("  Go to Jobs tab. The MERGE job will run in 15 seconds.")
    println("=" * 60)
    Thread.sleep(15000)

    import spark.implicits._

    // 1. Read 'Hot' Data (CSV export from Risk Engine - simulates GemFire Connector)
    // Use Java File API to avoid Hadoop NativeIO on Windows (UnsatisfiedLinkError)
    val emptySchema = org.apache.spark.sql.types.StructType(Seq(
      org.apache.spark.sql.types.StructField("tradeId", org.apache.spark.sql.types.StringType),
      org.apache.spark.sql.types.StructField("symbol", org.apache.spark.sql.types.StringType),
      org.apache.spark.sql.types.StructField("deskId", org.apache.spark.sql.types.StringType),
      org.apache.spark.sql.types.StructField("notional", org.apache.spark.sql.types.DoubleType),
      org.apache.spark.sql.types.StructField("status", org.apache.spark.sql.types.StringType),
      org.apache.spark.sql.types.StructField("timestamp", org.apache.spark.sql.types.LongType)
    ))
    val csvFile = new java.io.File(hotDataPath, "trades.csv")
    val activeStateDF = if (csvFile.exists() && csvFile.length() > 0) {
      // file:// URI with forward slashes avoids Windows NativeIO in Hadoop
      val uri = "file:///" + csvFile.getAbsolutePath.replace("\\", "/")
      spark.read.option("header", "true").option("inferSchema", "true").csv(uri)
    } else {
      println("WARN: No hot data at " + csvFile.getAbsolutePath + " - run Risk Engine and ingest trades first.")
      spark.createDataFrame(spark.sparkContext.emptyRDD[org.apache.spark.sql.Row], emptySchema)
    }

    // 2. Register as Temp View for SQL
    activeStateDF.createOrReplaceTempView("hot_trades")

    // 3. Create namespace and Iceberg table if not exists
    spark.sql("CREATE NAMESPACE IF NOT EXISTS risk_lake.compliance")
    spark.sql(
      """
        |CREATE TABLE IF NOT EXISTS risk_lake.compliance.trade_history (
        |  tradeId STRING,
        |  symbol STRING,
        |  deskId STRING,
        |  notional DOUBLE,
        |  status STRING,
        |  timestamp LONG
        |) USING iceberg
        |""".stripMargin)

    // 4. MERGE (Upsert) - only when we have data
    val rowCount = activeStateDF.count()
    if (rowCount > 0) {
      spark.sql(
        """
          |MERGE INTO risk_lake.compliance.trade_history AS target
          |USING hot_trades AS source
          |ON target.tradeId = source.tradeId
          |WHEN MATCHED THEN
          |  UPDATE SET
          |    target.status = source.status,
          |    target.notional = source.notional,
          |    target.timestamp = source.timestamp
          |WHEN NOT MATCHED THEN
          |  INSERT *
          |""".stripMargin)
      println("[OK] Intraday Risk Lakehouse synced with " + rowCount + " trades.")
    } else {
      println("No new trades to sync.")
    }

    // 5. Show result (for demo/screenshot)
    spark.sql("SELECT * FROM risk_lake.compliance.trade_history").show()

    println("")
    println("=" * 60)
    println("JOB COMPLETE - Capture Spark UI now:")
    println("  " + uiUrl + "/jobs/")
    println("  Click a job to see the DAG. You have 60 seconds.")
    println("=" * 60)
    val quickMode = args.length > 2 && args(2).equalsIgnoreCase("quick")
    if (quickMode) {
      println("Quick mode - exiting immediately.")
    } else {
      Thread.sleep(60000)
    }
    spark.stop()
  }
}
