from datetime import date, datetime
from decimal import Decimal
from typing import Any, List, Optional, Tuple

import psycopg

from db import DatabaseManager
from utils import ValidationError


class InventoryService:
    """Business logic and SQL operations for commercial_inventory."""

    def __init__(self, db: DatabaseManager) -> None:
        self.db = db

    # --- Items & Categories ---
    def list_items(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT eid, sku, name, category, mesure_unit, unit_price, active_status, refrigeration "
                    "FROM items ORDER BY eid;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def create_item(
        self, eid: int, sku: str, name: str, mesure_unit: str,
        active_status: str, refrigeration: bool, unit_price: Decimal, category: str
    ) -> None:
        def _tx(conn: psycopg.Connection) -> None:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO items (eid, sku, name, mesure_unit, active_status, refrigeration, unit_price, category)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s);
                    """,
                    (eid, sku, name, mesure_unit, active_status, refrigeration, unit_price, category),
                )
        self.db.run_transaction(_tx, idempotent=False)

    def update_item_price(self, sku: str, new_price: Decimal) -> int:
        def _tx(conn: psycopg.Connection) -> int:
            with conn.cursor() as cur:
                cur.execute(
                    "UPDATE items SET unit_price = %s WHERE sku = %s;",
                    (new_price, sku),
                )
                return cur.rowcount
        return self.db.run_transaction(_tx, idempotent=True)

    def update_item_status(self, sku: str, status: str) -> int:
        def _tx(conn: psycopg.Connection) -> int:
            with conn.cursor() as cur:
                cur.execute(
                    "UPDATE items SET active_status = %s WHERE sku = %s;",
                    (status, sku),
                )
                return cur.rowcount
        return self.db.run_transaction(_tx, idempotent=True)

    # --- Employees ---
    def list_employees(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT eid, branch_code, first_name, last_name, position, dep_name, birthdate "
                    "FROM employees ORDER BY eid;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def create_employee(
        self, eid: str, branch_code: str, first_name: str, last_name: str,
        position: str, dep_name: str, birthdate: date
    ) -> None:
        def _tx(conn: psycopg.Connection) -> None:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO employees (eid, branch_code, first_name, last_name, position, dep_name, birthdate)
                    VALUES (%s, %s, %s, %s, %s, %s, %s);
                    """,
                    (eid, branch_code, first_name, last_name, position, dep_name, birthdate),
                )
        self.db.run_transaction(_tx, idempotent=False)

    # --- Purchases & Sales ---
    def list_orders(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT order_id, customer_id, wh_code, channel_id, ordering_date, status, price "
                    "FROM purchases_sales ORDER BY ordering_date DESC, order_id;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def create_order_with_line(
        self, order_id: str, customer_id: Optional[str], wh_code: str,
        channel_id: Optional[str], status: str, sku: str, qty: Decimal, unit_price: Decimal
    ) -> None:
        total_price = qty * unit_price

        def _tx(conn: psycopg.Connection) -> None:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO purchases_sales (order_id, customer_id, wh_code, channel_id, ordering_date, status, price)
                    VALUES (%s, %s, %s, %s, CURRENT_DATE, %s, %s);
                    """,
                    (order_id, customer_id, wh_code, channel_id, status, total_price),
                )
                cur.execute(
                    """
                    INSERT INTO order_lines (order_id, line_no, sku, ordered, recieved, unit_price)
                    VALUES (%s, 1, %s, %s, %s, %s);
                    """,
                    (order_id, sku, qty, Decimal("0.00"), unit_price),
                )
        self.db.run_transaction(_tx, idempotent=False)

    # --- Warehouse Transfers ---
    def list_transfers(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT transfer_id, sku, source_code, destination_code, quantity, status, send_date "
                    "FROM transfers ORDER BY send_date DESC;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def create_transfer(
        self, transfer_id: str, balance_eid: int, sku: str,
        source_code: str, destination_code: str, quantity: Decimal
    ) -> None:
        if source_code == destination_code:
            raise ValidationError("Source and destination warehouses must be different.")

        def _tx(conn: psycopg.Connection) -> None:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT available FROM stock_balance WHERE eid = %s AND sku = %s AND warehouse_code = %s FOR UPDATE;",
                    (balance_eid, sku, source_code),
                )
                row = cur.fetchone()
                if not row:
                    raise ValidationError("Matching stock_balance record not found for source warehouse.")
                if row[0] < quantity:
                    raise ValidationError(f"Insufficient available stock ({row[0]}) for transfer ({quantity}).")

                cur.execute(
                    """
                    UPDATE stock_balance
                    SET available = available - %s, in_transit = in_transit + %s
                    WHERE eid = %s;
                    """,
                    (quantity, quantity, balance_eid),
                )
                cur.execute(
                    """
                    INSERT INTO transfers (transfer_id, balance_eid, sku, source_code, destination_code, quantity, status, send_date)
                    VALUES (%s, %s, %s, %s, %s, %s, 'in_transit', NOW());
                    """,
                    (transfer_id, balance_eid, sku, source_code, destination_code, quantity),
                )
        self.db.run_transaction(_tx, idempotent=False)

    # --- Reservations ---
    def list_reservations(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT res_id, sku, warehouse_code, order_id, quantity, state, expire_time "
                    "FROM reservations ORDER BY expire_time;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def create_reservation(
        self, res_id: str, sku: str, warehouse_code: str, order_id: str, quantity: Decimal
    ) -> None:
        def _tx(conn: psycopg.Connection) -> None:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT eid, available FROM stock_balance WHERE sku = %s AND warehouse_code = %s FOR UPDATE;",
                    (sku, warehouse_code),
                )
                row = cur.fetchone()
                if not row:
                    raise ValidationError("No stock_balance found for that SKU and warehouse.")
                balance_eid, available = row
                if available < quantity:
                    raise ValidationError(f"Insufficient available stock ({available}) to reserve ({quantity}).")

                cur.execute(
                    """
                    UPDATE stock_balance
                    SET available = available - %s, reversed = reversed + %s
                    WHERE eid = %s;
                    """,
                    (quantity, quantity, balance_eid),
                )
                cur.execute(
                    """
                    INSERT INTO reservations (res_id, sku, warehouse_code, order_id, quantity, state, expire_time)
                    VALUES (%s, %s, %s, %s, %s, 'active', NOW() + INTERVAL '24 hours');
                    """,
                    (res_id, sku, warehouse_code, order_id, quantity),
                )
        self.db.run_transaction(_tx, idempotent=False)

    # --- Stock Movements ---
    def list_stock_movements(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT id, balance_eid, emp_id, source_code, distination_code, movement_type, quantity, time_stamp "
                    "FROM stock_movements ORDER BY time_stamp DESC;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def record_stock_movement(
        self, mov_id: str, balance_eid: int, emp_id: Optional[str],
        source_code: Optional[str], distination_code: Optional[str],
        movement_type: str, reason: str, document_type: str, quantity: Decimal
    ) -> None:
        def _tx(conn: psycopg.Connection) -> None:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO stock_movements
                      (id, balance_eid, emp_id, source_code, distination_code, movement_type, reason, document_type, quantity, time_stamp)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, NOW());
                    """,
                    (mov_id, balance_eid, emp_id, source_code, distination_code, movement_type, reason, document_type, quantity),
                )
        self.db.run_transaction(_tx, idempotent=False)

    # --- Inventory Queries & Reports ---
    def list_stock_balances(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT eid, sku, warehouse_code, quantity, on_hand, reversed, available, in_transit, rop "
                    "FROM stock_balance ORDER BY eid;"
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)

    def low_stock_report(self) -> List[Tuple[Any, ...]]:
        def _query(conn: psycopg.Connection) -> List[Tuple[Any, ...]]:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT sb.sku, i.name, sb.warehouse_code, sb.available, sb.rop
                    FROM stock_balance sb
                    JOIN items i ON sb.sku = i.sku
                    WHERE sb.available <= sb.rop
                    ORDER BY sb.available ASC;
                    """
                )
                return cur.fetchall()
        return self.db.run_transaction(_query, idempotent=True)
