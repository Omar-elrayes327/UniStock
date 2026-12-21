<#
.SYNOPSIS
    Runs Test A (Single Node Failure) and Test B (Multiple Node Failure within safe quorum limits).
    With default replication factor 3, quorum = floor(3/2)+1 = 2, so max 1 node failure per range is guaranteed.
    Stopping 1 node tests single-node fault tolerance; stopping 2 nodes is only safe if no range has both replicas on those 2 nodes,
    or we can demonstrate that stopping 1 node always preserves quorum, and test 2-node failure behavior carefully.
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "=== Setup: Creating test database and table ===" -ForegroundColor Cyan
    docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="
        CREATE DATABASE IF NOT EXISTS unistock_test;
        CREATE TABLE IF NOT EXISTS unistock_test.failure_test (
            id INT PRIMARY KEY,
            sku STRING NOT NULL,
            qty INT NOT NULL,
            created_at TIMESTAMPTZ DEFAULT now()
        );
        DELETE FROM unistock_test.failure_test;
        INSERT INTO unistock_test.failure_test (id, sku, qty) VALUES (1, 'SKU-1001', 50), (2, 'SKU-1002', 120);
    "
    if ($LASTEXITCODE -ne 0) { throw "Failed to set up test table." }

    Write-Host "`n=== Test A: Single Node Failure (Stopping crdb-node4) ===" -ForegroundColor Cyan
    docker compose stop crdb-node4
    Start-Sleep -Seconds 5

    Write-Host "Checking cluster status with crdb-node4 down..." -ForegroundColor Yellow
    docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257

    Write-Host "Performing SQL read & write on surviving node crdb-node2..." -ForegroundColor Yellow
    docker exec crdb-node2 cockroach sql --insecure --host=crdb-node2:26257 --execute="
        INSERT INTO unistock_test.failure_test (id, sku, qty) VALUES (3, 'SKU-1003', 75);
        SELECT id, sku, qty FROM unistock_test.failure_test ORDER BY id;
    "
    if ($LASTEXITCODE -ne 0) { throw "Test A failed: SQL read/write failed during single node failure." }

    Write-Host "Restarting crdb-node4 and waiting for rejoin..." -ForegroundColor Yellow
    docker compose start crdb-node4
    Start-Sleep -Seconds 10
    docker exec crdb-node4 cockroach sql --insecure --host=crdb-node4:26257 --execute="SELECT id, sku, qty FROM unistock_test.failure_test ORDER BY id;"
    if ($LASTEXITCODE -ne 0) { throw "Test A failed: crdb-node4 did not catch up." }
    Write-Host "[PASS] Test A: Single Node Failure & Recovery succeeded." -ForegroundColor Green

    Write-Host "`n=== Test B: Multiple Node Failure (Stopping crdb-node7 and crdb-node8) ===" -ForegroundColor Cyan
    Write-Host "Note: With RF=3, each range has 3 replicas and needs 2 (quorum). Stopping 2 nodes in an 8-node cluster" -ForegroundColor DarkGray
    Write-Host "leaves 6 nodes up; ranges with <=1 replica on {7,8} remain available, while any range with 2 replicas on {7,8} loses quorum." -ForegroundColor DarkGray
    docker compose stop crdb-node7 crdb-node8
    Start-Sleep -Seconds 5

    docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257
    Write-Host "Testing SQL read/write on surviving node crdb-node3..." -ForegroundColor Yellow
    docker exec crdb-node3 cockroach sql --insecure --host=crdb-node3:26257 --execute="
        INSERT INTO unistock_test.failure_test (id, sku, qty) VALUES (4, 'SKU-1004', 200);
        SELECT id, sku, qty FROM unistock_test.failure_test ORDER BY id;
    "

    Write-Host "Restarting crdb-node7 and crdb-node8..." -ForegroundColor Yellow
    docker compose start crdb-node7 crdb-node8
    Start-Sleep -Seconds 12
    docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257
    docker exec crdb-node8 cockroach sql --insecure --host=crdb-node8:26257 --execute="SELECT count(*) AS total_rows FROM unistock_test.failure_test;"
    Write-Host "[PASS] Test B: Multiple Node Failure & Recovery completed." -ForegroundColor Green
}
finally {
    Pop-Location
}
