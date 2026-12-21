import os
import sys
from decimal import Decimal
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "application"))

from db import DatabaseManager, TransactionError
from services import InventoryService
from utils import ValidationError


def get_service() -> tuple[DatabaseManager, InventoryService]:
    os.environ.setdefault(
        "CRDB_HOSTS",
        "localhost:26257,localhost:26258,localhost:26259,localhost:26260,localhost:26261,localhost:26262,localhost:26263,localhost:26264",
    )
    db = DatabaseManager()
    return db, InventoryService(db)


def test_crud_and_constraints() -> None:
    db, svc = get_service()
    test_eid = 9910
    test_sku = "SKU-FUNC-9910"

    # 1. Create & Read
    svc.create_item(test_eid, test_sku, "Func Test Item", "piece", "active", False, Decimal("25.00"), "Electronics")
    items = [r for r in svc.list_items() if r[0] == test_eid]
    assert len(items) == 1 and items[0][1] == test_sku

    # 2. Duplicate PK / UNIQUE rejection
    try:
        svc.create_item(test_eid, test_sku, "Dup", "piece", "active", False, Decimal("25.00"), "Electronics")
        raise AssertionError("Expected TransactionError on duplicate PK.")
    except TransactionError:
        pass

    # 3. CHECK constraint rejection (invalid category)
    try:
        svc.create_item(9911, "SKU-BAD-CAT", "Bad Cat", "piece", "active", False, Decimal("10.00"), "InvalidCategory")
        raise AssertionError("Expected TransactionError on CHECK constraint violation.")
    except TransactionError:
        pass

    # 4. FK constraint rejection (invalid warehouse)
    try:
        svc.create_employee("EMP-BAD-99", "WH-NOPE", "A", "B", "Staff", "Shipping", __import__("datetime").date(1990, 1, 1))
        raise AssertionError("Expected TransactionError on FK violation.")
    except TransactionError:
        pass

    # 5. Rollback on partial failure
    try:
        def _failing_tx(conn):
            with conn.cursor() as cur:
                cur.execute("UPDATE items SET unit_price = 99.00 WHERE eid = %s;", (test_eid,))
                raise RuntimeError("Simulated mid-transaction failure")
        db.run_transaction(_failing_tx, idempotent=False)
    except RuntimeError:
        pass
    items_after = [r for r in svc.list_items() if r[0] == test_eid]
    assert items_after[0][5] == Decimal("25.00"), "Rollback failed: price was modified!"

    # Cleanup
    def _cleanup(conn):
        with conn.cursor() as cur:
            cur.execute("DELETE FROM items WHERE eid = %s;", (test_eid,))
    db.run_transaction(_cleanup, idempotent=True)
    print("[PASS] test_crud_and_constraints")


if __name__ == "__main__":
    test_crud_and_constraints()
