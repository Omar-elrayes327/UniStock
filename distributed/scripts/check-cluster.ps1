<#
.SYNOPSIS
    Verifies cluster connectivity, node registration, and SQL execution across nodes.
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "=== 1. Docker Container Status ===" -ForegroundColor Cyan
    docker compose ps

    Write-Host "`n=== 2. CockroachDB Node Status ===" -ForegroundColor Cyan
    docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257
    if ($LASTEXITCODE -ne 0) { throw "Failed to query node status." }

    Write-Host "`n=== 3. SQL Connectivity Check Across All 8 Nodes ===" -ForegroundColor Cyan
    1..8 | ForEach-Object {
        $node = "crdb-node$_"
        $res = docker exec $node cockroach sql --insecure --host="${node}:26257" --execute="SELECT crdb_internal.node_id() AS node_id, current_database() AS db, now() AS ts;" --format=tsv 2>&1
        if ($LASTEXITCODE -eq 0) {
            $row = ($res | Select-Object -Last 1)
            Write-Host "  [OK] $node -> $row" -ForegroundColor Green
        }
        else {
            Write-Host "  [FAIL] $node -> $res" -ForegroundColor Red
        }
    }
}
finally {
    Pop-Location
}
