<#
.SYNOPSIS
    Inspects CockroachDB v23.1 replication settings, range distribution, and quorum health.
#>
$ErrorActionPreference = "Stop"
$DistributedDir = Split-Path -Parent $PSScriptRoot
Push-Location $DistributedDir

try {
    Write-Host "=== 1. Default Zone Replication Configuration ===" -ForegroundColor Cyan
    docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="SHOW ZONE CONFIGURATION FOR RANGE default;"

    Write-Host "`n=== 2. Cluster Range & Replica Health Summary ===" -ForegroundColor Cyan
    docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="
        SELECT
            count(*) AS total_ranges,
            count(*) FILTER (WHERE array_length(replicas, 1) < 3) AS under_replicated_ranges,
            count(*) FILTER (WHERE array_length(replicas, 1) >= 3) AS healthy_replicated_ranges
        FROM crdb_internal.ranges_no_leases;
    "

    Write-Host "`n=== 3. Replica Distribution Across Nodes ===" -ForegroundColor Cyan
    docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="
        SELECT
            unnest(replicas) AS node_id,
            count(*) AS replica_count
        FROM crdb_internal.ranges_no_leases
        GROUP BY node_id
        ORDER BY node_id;
    "

    Write-Host "`n=== 4. Leaseholder Distribution Across Nodes ===" -ForegroundColor Cyan
    docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="
        SELECT
            lease_holder AS node_id,
            count(*) AS leaseholder_count
        FROM crdb_internal.ranges
        GROUP BY lease_holder
        ORDER BY lease_holder;
    "
}
finally {
    Pop-Location
}
