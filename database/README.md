# UniStock — `commercial_inventory` Database Deployment

This directory contains the approved ERD-derived SQL schema, seed data script, and deployment verification script for the **Commercial Store Inventory System** running on the 8-node CockroachDB v23.1.28 cluster.

## 1. Execution Dependency Order

1. **Database Creation**: `CREATE DATABASE IF NOT EXISTS commercial_inventory;`
2. **Tables**: [tables.sql](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/database/tables.sql) — creates all 17 tables.
3. **General Constraints**: [general_constraints.sql](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/database/general_constraints.sql) — adds 7 `UNIQUE` constraints and 29 `FOREIGN KEY` constraints.
4. **Check Constraints**: [check_constraints.sql](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/database/check_constraints.sql) — adds `CHECK` constraints across all tables.
5. **Indexes**: [indexes.sql](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/database/indexes.sql) — creates secondary indexes.
6. **Seed Data**: [seed.sql](file:///c:/Users/Omar-Elrayes/Downloads/unistock%20project/database/seed.sql) — idempotent (`ON CONFLICT DO NOTHING`) test data for all 17 tables.

## 2. Deployment & Verification Commands

```powershell
# 1. Create database
docker exec crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --execute="CREATE DATABASE IF NOT EXISTS commercial_inventory;"

# 2. Execute schema scripts in dependency order
Get-Content "database\tables.sql" -Raw | docker exec -i crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory
Get-Content "database\general_constraints.sql" -Raw | docker exec -i crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory
Get-Content "database\check_constraints.sql" -Raw | docker exec -i crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory
Get-Content "database\indexes.sql" -Raw | docker exec -i crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory

# 3. Load seed data
Get-Content "database\seed.sql" -Raw | docker exec -i crdb-node1 cockroach sql --insecure --host=crdb-node1:26257 --database=commercial_inventory

# 4. Verify deployment
powershell -ExecutionPolicy Bypass -File "database\verify_deployment.ps1"
```

## 3. Execution Report

### Successful Operations
- **Database Creation**: `commercial_inventory` created on the existing 8-node cluster without reinitializing.
- **Tables (`tables.sql`)**: All 17 tables created (`warehouse`, `items`, `stock_balance`, `customers`, `channels`, `channel_allocation`, `employees`, `purchases_sales`, `order_lines`, `transfers`, `reservations`, `returns`, `inv_logs`, `stock_movements`, `movement_channel_impact`, `channel_order_governance`, `order_stock_fulfillment`).
- **Constraints (`general_constraints.sql`, `check_constraints.sql`)**: Verified `17` `PRIMARY KEY`, `7` `UNIQUE`, `29` `FOREIGN KEY`, and `120` `CHECK` constraints in `information_schema.table_constraints`.
- **Indexes & Views (`indexes.sql`)**: 18 `CREATE INDEX` statements and 5 `CREATE VIEW` statements (`v_customers_with_age`, `v_employees_with_age`, `v_orders_summary`, `v_returns_detail`, `v_stock_movements_detail`) succeeded after replacing `age(current_date(), birthdate)` with CockroachDB v23.1-compatible calendar-year arithmetic.
- **Seed Data (`seed.sql`)**: All 17 tables populated with valid test records respecting all PKs, FKs, and CHECK constraints.
- **Referential Integrity & Join Verification (`verify_deployment.ps1`)**: Multi-table join query returned 2 expected order lines; negative FK test (`EMP-BAD` with `WH-NONEXISTENT`) was rejected with SQLSTATE `23503`.
- **Cluster Replication**: `107` total ranges, `0` under-replicated ranges.

### Failed Operations
- **`indexes.sql` (last statement)**: `ERROR: column "secon" does not exist (SQLSTATE: 42703)`. Preserved `indexes.sql` unmodified per the rule not to modify existing schema files.

### Unverified Operations
- None.
