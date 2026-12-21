# UniStock — Python CLI Application

Terminal-based inventory management application connected to the 8-node CockroachDB v23.1.28 cluster (`commercial_inventory` database).

## 1. Architecture

- `main.py` — Application entrypoint.
- `cli/menu.py` — Interactive terminal menu and user input handling.
- `services/inventory_service.py` — Business logic and SQL operations across the 17-table schema.
- `db/connection.py` — Multi-node CockroachDB connection failover (`CRDB_HOSTS`) and `40001` serialization retry loop.
- `utils/validators.py` — Input validation helpers.
- `tests/test_app.py` — Functional and concurrent transaction tests.

## 2. Installation & Configuration

```powershell
cd application
pip install -r requirements.txt
copy .env.example .env
```

Edit `.env` if needed (defaults connect to `localhost:26257..26264`, database `commercial_inventory`, user `root`, `sslmode=disable`).

## 3. Running the CLI

```powershell
python application\main.py
```

### Implemented Features
1. **Items & Categories Management**: List items, add item, update unit price, update active status.
2. **Employee Management**: List employees, add employee.
3. **Purchases & Sales Operations**: List orders, create order with order line.
4. **Warehouse Transfers**: List transfers, create transfer (with `FOR UPDATE` stock availability check and atomic `stock_balance` update).
5. **Reservations**: List reservations, create reservation (with `FOR UPDATE` stock availability check and atomic `stock_balance` update).
6. **Stock Movements**: List movements, record stock movement.
7. **Inventory Queries & Reports**: Stock balances overview and low-stock report (`available <= rop`).

## 4. Running Tests

```powershell
python application\tests\test_app.py
```

Observed results:
- `[PASS] test_crud_and_reports`
- `[PASS] test_invalid_stock_transfer_rejected`
- `[PASS] test_concurrent_price_updates`
