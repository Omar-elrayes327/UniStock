import concurrent.futures
import os
import sys
from decimal import Decimal
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from db import DatabaseManager, TransactionError
from services import InventoryService
from utils import ValidationError


def test_crud_and_reports() -> None:
    os.environ.setdefault(
        "CRDB_HOSTS",
        "localhost:26257,localhost:26258,localhost:26259,localhost:26260,localhost:26261,localhost:26262,localhost:26263,localhost:26264",
    )
    db = DatabaseManager()
    svc = InventoryService(db)

    items = svc.list_items()
    assert len(items) >= 3, "Expected at least 3 seeded items."

    # Create, update, and clean up a test item
    test_eid = 9901
    test_sku = "SKU-TEST-9901"
    svc.create_item(test_eid, test_sku, "Test Scanner", "piece", "active", False, Decimal("50.00"), "Electronics")
    assert svc.update_item_price(test_sku, Decimal("55.00")) == 1
    assert svc.update_item_status(test_sku, "inactive") == 1

    def _cleanup(conn):
        with conn.cursor() as cur:
            cur.execute("DELETE FROM items WHERE eid = %s;", (test_eid,))
    db.run_transaction(_cleanup, idempotent=True)
    print("[PASS] test_crud_and_reports")


def test_invalid_stock_transfer_rejected() -> None:
    db = DatabaseManager()
    svc = InventoryService(db)
    try:
        svc.create_transfer("TRF-BAD-1", 2001, "SKU-ELC-001", "WH-CAI-01", "WH-ALX-01", Decimal("999999.000"))
        raise AssertionError("Expected ValidationError for insufficient stock.")
    except ValidationError:
        print("[PASS] test_invalid_stock_transfer_rejected")


def test_concurrent_price_updates() -> None:
    db = DatabaseManager()
    svc = InventoryService(db)

    def _worker(i: int) -> int:
        return svc.update_item_price("SKU-ELC-001", Decimal(f"{125 + i}.50"))

    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        results = list(pool.map(_worker, range(6)))
    assert all(r == 1 for r in results)
    # Restore original seeded price
    svc.update_item_price("SKU-ELC-001", Decimal("125.50"))
    print("[PASS] test_concurrent_price_updates")


if __name__ == "__main__":
    test_crud_and_reports()
    test_invalid_stock_transfer_rejected()
    test_concurrent_price_updates()
    print("ALL FUNCTIONAL & CONCURRENCY TESTS PASSED.")
