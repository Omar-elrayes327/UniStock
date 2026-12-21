<#
.SYNOPSIS
    Stops all 8 CockroachDB containers while preserving persistent volumes.
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "Stopping 8-node CockroachDB cluster (volumes preserved)..." -ForegroundColor Cyan
    docker compose stop
    if ($LASTEXITCODE -ne 0) { throw "Failed to stop cluster." }
    docker compose ps
}
finally {
    Pop-Location
}
