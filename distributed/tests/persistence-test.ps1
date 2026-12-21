<#
.SYNOPSIS
    Runs Test C: Data Persistence across full cluster stop and restart.
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "=== Test C: Data Persistence ===" -ForegroundColor Cyan
    Write-Host "Inserting persistent marker record..." -ForegroundColor Yellow
    docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="
        CREATE DATABASE IF NOT EXISTS unistock_test;
        CREATE TABLE IF NOT EXISTS unistock_test.persistence_test (
            id INT PRIMARY KEY,
            marker STRING NOT NULL,
            written_at TIMESTAMPTZ DEFAULT now()
        );
        UPSERT INTO unistock_test.persistence_test (id, marker) VALUES (1, 'PERSIST_CHECK_V1');
    "
    if ($LASTEXITCODE -ne 0) { throw "Failed to write persistence marker." }

    Write-Host "Stopping all 8 containers (volumes preserved)..." -ForegroundColor Yellow
    docker compose stop
    Start-Sleep -Seconds 3

    Write-Host "Starting all 8 containers..." -ForegroundColor Yellow
    docker compose start
    Start-Sleep -Seconds 10

    Write-Host "Verifying persisted data on crdb-node5..." -ForegroundColor Yellow
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $verified = $false
    for ($i = 1; $i -le 10; $i++) {
        $result = docker exec crdb-node5 cockroach sql --insecure --host=crdb-node5:26257 --execute="SELECT id, marker FROM unistock_test.persistence_test WHERE id = 1;" --format=tsv 2>&1
        if ($LASTEXITCODE -eq 0 -and (($result -join "`n") -match "PERSIST_CHECK_V1")) {
            $verified = $true
            break
        }
        Start-Sleep -Seconds 3
    }
    $ErrorActionPreference = $prevPref
    if (-not $verified) {
        throw "Test C failed: Persisted data not found after restart. Output: $($result -join "`n")"
    }
    Write-Host ($result -join "`n") -ForegroundColor Green
    Write-Host "[PASS] Test C: Data Persistence verified across full cluster restart." -ForegroundColor Green
}
finally {
    Pop-Location
}
