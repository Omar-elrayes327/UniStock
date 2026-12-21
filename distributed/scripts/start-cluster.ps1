<#
.SYNOPSIS
    Pulls the CockroachDB v23.1 image (if requested or missing) and starts all 8 nodes.
#>
param(
    [switch]$Pull
)

$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    if ($Pull) {
        Write-Host "Pulling CockroachDB image..." -ForegroundColor Cyan
        docker compose pull
        if ($LASTEXITCODE -ne 0) { throw "Failed to pull CockroachDB image." }
    }

    Write-Host "Starting 8-node CockroachDB cluster..." -ForegroundColor Cyan
    docker compose up -d
    if ($LASTEXITCODE -ne 0) { throw "Failed to start CockroachDB containers." }

    Write-Host "Waiting for containers to be running..." -ForegroundColor Cyan
    Start-Sleep -Seconds 5
    docker compose ps
}
finally {
    Pop-Location
}
