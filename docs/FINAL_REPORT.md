# UniStock — Commercial Store Inventory System: Final Project Report

## 1. Introduction and Objectives
UniStock is a distributed Commercial Store Inventory System designed to manage warehouses, items, stock balances, employees, purchases/sales orders, transfers, reservations, returns, and stock movements on an **8-node CockroachDB v23.1.28** cluster using a **Python 3.11 CLI application**.

## 2. Database Design and ERD
- **Target Database**: `commercial_inventory`
- **Tables**: 17 normalized tables (`warehouse`, `items`, `stock_balance`, `customers`, `channels`, `channel_allocation`, `employees`, `purchases_sales`, `order_lines`, `transfers`, `reservations`, `returns`, `inv_logs`, `stock_movements`, `movement_channel_impact`, `channel_order_governance`, `order_stock_fulfillment`).
- **Constraints & Views**: `17` Primary Keys, `7` Unique constraints, `29` Foreign Keys, `120` Check constraints, `18` secondary `idx_*` indexes, and `5` views (`v_customers_with_age`, `v_employees_with_age`, `v_orders_summary`, `v_returns_detail`, `v_stock_movements_detail`).
- **CockroachDB v23.1 Fix**: Replaced `age(current_date(), birthdate)` (unsupported `age(date, date)`, `SQLSTATE: 42883`) in `database/indexes.sql` with exact calendar-year arithmetic using `EXTRACT(YEAR/MONTH/DAY)` and `CASE`. All 5 views now create and execute cleanly.

## 3. Distributed Architecture & 4. CockroachDB Cluster Implementation
- **Orchestration**: Docker Compose (`distributed/docker-compose.yml`) running 8 symmetric CockroachDB v23.1.28 containers (`crdb-node1`–`crdb-node8`) on `unistock-crdb-net` with 8 named persistent volumes (`crdb-data-1`–`crdb-data-8`).
- **Replication & Quorum**: Default zone `num_replicas = 3` (Raft consensus, quorum = 2 replicas, guaranteed tolerance of 1 node failure per range). `106/106` ranges healthy with `0` under-replicated ranges.

## 5. Application Architecture and CLI Features
- Modular Python CLI in `application/`:
  - `cli/menu.py`: Interactive terminal menus for all 7 functional areas.
  - `services/inventory_service.py`: Business logic & SQL queries.
  - `db/connection.py`: Multi-node failover (`CRDB_HOSTS`) and transaction retry loop.
  - `utils/validators.py`: Input validation.

## 6. Transaction Handling
- Uses `psycopg` `with conn.transaction():` for atomic `COMMIT`/`ROLLBACK`.
- Retries `SQLSTATE 40001` (`SerializationFailure`) with exponential backoff + jitter.
- Guards `OperationalError` retries with an `idempotent` flag to prevent duplicate writes.
- Uses `SELECT ... FOR UPDATE` on `stock_balance` during transfers and reservations to prevent negative stock.

## 7. Functional Testing (`tests/test_functional.py`)
- **Result**: **PASS** — Verified CRUD, duplicate PK rejection, CHECK constraint rejection, FK constraint rejection, and transaction rollback on mid-transaction failure.

## 8. Concurrent and Stress Testing (`tests/test_concurrency_stress.py`)
- **Configuration**: 8 concurrent worker threads × 5 operations each (`40` total operations) against shared `SKU-ELC-001`.
- **Observed Results**:
  - Total Operations: `40` (`40` succeeded, `0` failed)
  - Total Time: `0.924 s`
  - Throughput: `43.29 TPS`
  - Latency: Avg `168.24 ms`, P95 `194.33 ms`, P99 `197.35 ms`

## 9. Node Failure and Recovery Results (`distributed/tests/`)
- **Test A (Single Node Failure)**: Stopped `crdb-node4`; surviving nodes served reads/writes; `crdb-node4` rejoined and caught up. **PASS**.
- **Test B (Multiple Node Failure)**: Stopped `crdb-node7` and `crdb-node8`; surviving nodes served reads/writes; all 8 nodes recovered with 4/4 rows intact. **PASS**.
- **Test C (Data Persistence)**: Stopped and restarted all 8 containers; `PERSIST_CHECK_V1` persisted across restart. **PASS**.
- **Application-Level Failover (`DatabaseManager` + `InventoryService`)**: Stopped `crdb-node1` (`localhost:26257`) while `InventoryService.list_items()` and `list_stock_balances()` ran; `DatabaseManager` automatically failed over to surviving nodes (`3 items, 3 balances` returned), and `crdb-node1` was restarted cleanly. **PASS**.

## 10. Performance & Resource Analysis (`docker stats --no-stream`)
- CPU usage per node: `3.45%` – `6.01%`
- Memory usage per node: `241 MiB` – `380.6 MiB` (`15.69%` – `24.78%` of `1.5 GiB` limit)

## 11. Limitations and Conclusion
- Running 8 nodes on one physical host shares a single hardware failure domain and requires per-node memory/CPU caps (`1536m`, `1.0` CPU).
- `--insecure` mode is used for local development; production requires TLS certificates (`--certs-dir`).
- Overall, the system is functional, persistent, and ready for further application development.
