# Optional: Fix Spark/Hadoop NativeIO error on Windows
# Only run if you see: UnsatisfiedLinkError: org.apache.hadoop.io.nativeio.NativeIO$Windows.access0
# The Spark job now reads trades.csv directly (no glob) to avoid this - try run-demo first.

$hadoopDir = "$env:USERPROFILE\hadoop"
$binDir = "$hadoopDir\bin"
New-Item -ItemType Directory -Force -Path $binDir | Out-Null

Write-Host "Downloading winutils and hadoop.dll for Hadoop 2.7.1..." -ForegroundColor Yellow
$base = "https://raw.githubusercontent.com/steveloughran/winutils/master/hadoop-2.7.1/bin"
Invoke-WebRequest -Uri "$base/winutils.exe" -OutFile "$binDir\winutils.exe" -UseBasicParsing
Invoke-WebRequest -Uri "$base/hadoop.dll" -OutFile "$binDir\hadoop.dll" -UseBasicParsing

[Environment]::SetEnvironmentVariable("HADOOP_HOME", $hadoopDir, "User")
$env:HADOOP_HOME = $hadoopDir
$env:PATH = "$binDir;$env:PATH"

Write-Host "HADOOP_HOME set to $hadoopDir" -ForegroundColor Green
Write-Host "Restart your terminal, then run: .\run-demo.bat" -ForegroundColor Gray
