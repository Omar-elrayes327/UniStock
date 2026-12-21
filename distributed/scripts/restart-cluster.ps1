<#
.SYNOPSIS
    Restarts all 8 CockroachDB containers and verifies cluster health.
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "Restarting 8-node CockroachDB cluster..." -ForegroundColor Cyan
    docker compose restart
    if ($LASTEXITCODE -ne 0) { throw "Failed to restart cluster." }

    Write-Host "Waiting for nodes to stabilize..." -ForegroundColor Cyan
    Start-Sleep -Seconds 8
    docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257
}
finally {
    Pop-Location
}
