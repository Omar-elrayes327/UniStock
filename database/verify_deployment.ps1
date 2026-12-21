<#
.SYNOPSIS
    Verifies the commercial_inventory database deployment on the 8-node CockroachDB v23.1 cluster.
#>
$ErrorActionPreference = "Stop"

Write-Host "=== 1. Tables in commercial_inventory ===" -ForegroundColor Cyan
docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory --execute="SHOW TABLES;"

Write-Host "`n=== 2. Seed Data Row Counts ===" -ForegroundColor Cyan
docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory --execute="
SELECT 'warehouse' AS tbl, count(*) AS cnt FROM warehouse
UNION ALL SELECT 'items', count(*) FROM items
UNION ALL SELECT 'stock_balance', count(*) FROM stock_balance
UNION ALL SELECT 'customers', count(*) FROM customers
UNION ALL SELECT 'channels', count(*) FROM channels
UNION ALL SELECT 'channel_allocation', count(*) FROM channel_allocation
UNION ALL SELECT 'employees', count(*) FROM employees
UNION ALL SELECT 'purchases_sales', count(*) FROM purchases_sales
UNION ALL SELECT 'order_lines', count(*) FROM order_lines
UNION ALL SELECT 'transfers', count(*) FROM transfers
UNION ALL SELECT 'reservations', count(*) FROM reservations
UNION ALL SELECT 'returns', count(*) FROM returns
UNION ALL SELECT 'inv_logs', count(*) FROM inv_logs
UNION ALL SELECT 'stock_movements', count(*) FROM stock_movements
UNION ALL SELECT 'movement_channel_impact', count(*) FROM movement_channel_impact
UNION ALL SELECT 'channel_order_governance', count(*) FROM channel_order_governance
UNION ALL SELECT 'order_stock_fulfillment', count(*) FROM order_stock_fulfillment
ORDER BY tbl;
"

Write-Host "`n=== 3. Constraints Summary ===" -ForegroundColor Cyan
docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory --execute="
SELECT constraint_type, count(*) AS cnt
FROM information_schema.table_constraints
WHERE table_schema = 'public'
GROUP BY constraint_type
ORDER BY constraint_type;
"

Write-Host "`n=== 4. Join Query & Referential Integrity Check ===" -ForegroundColor Cyan
docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory --execute="
SELECT ps.order_id, c.f_name || ' ' || c.last_name AS customer, w.name AS warehouse, i.sku, ol.ordered, ol.unit_price
FROM purchases_sales ps
JOIN customers c ON ps.customer_id = c.id
JOIN warehouse w ON ps.wh_code = w.code
JOIN order_lines ol ON ps.order_id = ol.order_id
JOIN items i ON ol.sku = i.sku
ORDER BY ps.order_id;
"

Write-Host "`n=== 5. Negative FK Test (Expected to Fail) ===" -ForegroundColor Cyan
$prevPref = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$fkOut = docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory --execute="INSERT INTO employees (eid, branch_code, first_name, last_name, position, dep_name, birthdate) VALUES ('EMP-BAD', 'WH-NONEXISTENT', 'Test', 'User', 'Staff', 'Shipping', '1990-01-01');" 2>&1
$fkExit = $LASTEXITCODE
$ErrorActionPreference = $prevPref
if ($fkExit -ne 0 -and ($fkOut -match "23503|foreign key")) {
    Write-Host "[PASS] Foreign key constraint rejected invalid branch_code." -ForegroundColor Green
} else {
    throw "Expected FK violation did not occur: $fkOut"
}

Write-Host "`n=== 6. Cluster Range & Replication Health ===" -ForegroundColor Cyan
docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory --execute="
SELECT
    count(*) AS total_ranges,
    count(*) FILTER (WHERE array_length(replicas, 1) < 3) AS under_replicated_ranges
FROM crdb_internal.ranges_no_leases;
"
