<#
.SYNOPSIS
    Initializes the 8-node CockroachDB cluster exactly once (idempotent).
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "Checking if cluster is already initialized..." -ForegroundColor Cyan
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $statusOutput = docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257 2>&1
    $statusExit = $LASTEXITCODE
    $ErrorActionPreference = $prevPref
    if ($statusExit -eq 0) {
        Write-Host "Cluster is ALREADY initialized. Skipping 'cockroach init'." -ForegroundColor Green
        $statusOutput
        exit 0
    }

    Write-Host "Initializing CockroachDB cluster via crdb-node1..." -ForegroundColor Cyan
    $ErrorActionPreference = "Continue"
    $initOutput = docker exec crdb-node1 cockroach init --insecure --host=crdb-node1:26257 2>&1
    $initExit = $LASTEXITCODE
    $ErrorActionPreference = $prevPref
    if ($initExit -ne 0) {
        if ($initOutput -match "cluster has already been initialized") {
            Write-Host "Cluster was already initialized." -ForegroundColor Green
        }
        else {
            throw "Cluster initialization failed: $initOutput"
        }
    }
    else {
        Write-Host $initOutput -ForegroundColor Green
    }

    Write-Host "Waiting for all 8 nodes to join..." -ForegroundColor Cyan
    $maxAttempts = 15
    for ($i = 1; $i -le $maxAttempts; $i++) {
        $nodes = docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257 --format=tsv 2>$null
        if ($LASTEXITCODE -eq 0) {
            $liveCount = ($nodes | Select-Object -Skip 1 | Measure-Object).Count
            if ($liveCount -ge 8) {
                Write-Host "All 8 nodes have joined the cluster!" -ForegroundColor Green
                docker exec crdb-node1 cockroach node status --insecure --host=crdb-node1:26257
                exit 0
            }
        }
        Start-Sleep -Seconds 2
    }

    Write-Warning "Cluster initialized, but fewer than 8 nodes reported within timeout. Run check-cluster.ps1 to inspect."
}
finally {
    Pop-Location
}
