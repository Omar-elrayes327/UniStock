from datetime import date
from tabulate import tabulate

from db import TransactionError
from services import InventoryService
from utils import (
    ValidationError,
    validate_choice,
    validate_non_empty,
    validate_positive_decimal,
    validate_positive_int,
)


class InventoryCLI:
    """Interactive terminal menu for the Commercial Store Inventory System."""

    def __init__(self, service: InventoryService) -> None:
        self.service = service

    def run(self) -> None:
        while True:
            print("\n=== UniStock Commercial Inventory CLI ===")
            print("1. Items & Categories Management")
            print("2. Employee Management")
            print("3. Purchases & Sales Operations")
            print("4. Warehouse Transfers")
            print("5. Reservations")
            print("6. Stock Movements")
            print("7. Inventory Queries & Reports")
            print("0. Exit")

            choice = input("Select an option: ").strip()
            try:
                if choice == "1":
                    self._items_menu()
                elif choice == "2":
                    self._employees_menu()
                elif choice == "3":
                    self._orders_menu()
                elif choice == "4":
                    self._transfers_menu()
                elif choice == "5":
                    self._reservations_menu()
                elif choice == "6":
                    self._movements_menu()
                elif choice == "7":
                    self._reports_menu()
                elif choice == "0":
                    print("Goodbye.")
                    break
                else:
                    print("Invalid option. Please choose 0-7.")
            except (ValidationError, TransactionError, ValueError) as exc:
                print(f"[ERROR] {exc}")

    def _items_menu(self) -> None:
        print("\n--- Items & Categories ---")
        print("1. List all items")
        print("2. Add new item")
        print("3. Update item unit price")
        print("4. Update item active status")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_items()
            print(tabulate(rows, headers=["EID", "SKU", "Name", "Category", "Unit", "Price", "Status", "Refrig"], tablefmt="psql"))
        elif sub == "2":
            eid = validate_positive_int(input("Item EID (int): "), "EID")
            sku = validate_non_empty(input("SKU: "), "SKU")
            name = validate_non_empty(input("Name: "), "Name")
            unit = validate_choice(input("Measure Unit (piece/pack/carton/box/kg/litre): "), ["piece", "pack", "carton", "box", "kg", "litre"], "Measure Unit")
            status = validate_choice(input("Status (active/inactive/new/discontinued/blocked): "), ["active", "inactive", "new", "discontinued", "blocked"], "Status")
            refrig = input("Refrigeration (y/n): ").strip().lower() == "y"
            price = validate_positive_decimal(input("Unit Price: "), "Unit Price")
            category = validate_non_empty(input("Category (e.g. Food, Electronics, Beverages): "), "Category")
            self.service.create_item(eid, sku, name, unit, status, refrig, price, category)
            print("Item created successfully.")
        elif sub == "3":
            sku = validate_non_empty(input("SKU: "), "SKU")
            price = validate_positive_decimal(input("New Unit Price: "), "Unit Price")
            updated = self.service.update_item_price(sku, price)
            print(f"Updated {updated} item(s).")
        elif sub == "4":
            sku = validate_non_empty(input("SKU: "), "SKU")
            status = validate_choice(input("New Status (active/inactive/new/discontinued/blocked): "), ["active", "inactive", "new", "discontinued", "blocked"], "Status")
            updated = self.service.update_item_status(sku, status)
            print(f"Updated {updated} item(s).")

    def _employees_menu(self) -> None:
        print("\n--- Employee Management ---")
        print("1. List employees")
        print("2. Add employee")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_employees()
            print(tabulate(rows, headers=["EID", "Branch", "First", "Last", "Position", "Department", "Birthdate"], tablefmt="psql"))
        elif sub == "2":
            eid = validate_non_empty(input("Employee EID: "), "EID")
            branch = validate_non_empty(input("Branch Warehouse Code: "), "Branch Code")
            fname = validate_non_empty(input("First Name: "), "First Name")
            lname = validate_non_empty(input("Last Name: "), "Last Name")
            pos = validate_non_empty(input("Position: "), "Position")
            dep = validate_choice(input("Department (Receiving/Storage/Inventory Control/Picking/Packing/Shipping/Returns/Administration): "), ["Receiving", "Storage", "Inventory Control", "Picking", "Packing", "Shipping", "Returns", "Administration"], "Department")
            bdate = date.fromisoformat(validate_non_empty(input("Birthdate (YYYY-MM-DD): "), "Birthdate"))
            self.service.create_employee(eid, branch, fname, lname, pos, dep, bdate)
            print("Employee created successfully.")

    def _orders_menu(self) -> None:
        print("\n--- Purchases & Sales ---")
        print("1. List orders")
        print("2. Create order with line")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_orders()
            print(tabulate(rows, headers=["Order ID", "Customer", "Warehouse", "Channel", "Date", "Status", "Price"], tablefmt="psql"))
        elif sub == "2":
            oid = validate_non_empty(input("Order ID: "), "Order ID")
            cid = input("Customer ID (or blank): ").strip() or None
            wh = validate_non_empty(input("Warehouse Code: "), "Warehouse Code")
            ch = input("Channel ID (or blank): ").strip() or None
            status = validate_choice(input("Status (draft/pending/confirmed/completed): "), ["draft", "pending", "confirmed", "completed"], "Status")
            sku = validate_non_empty(input("SKU: "), "SKU")
            qty = validate_positive_decimal(input("Quantity: "), "Quantity")
            price = validate_positive_decimal(input("Unit Price: "), "Unit Price")
            self.service.create_order_with_line(oid, cid, wh, ch, status, sku, qty, price)
            print("Order created successfully.")

    def _transfers_menu(self) -> None:
        print("\n--- Warehouse Transfers ---")
        print("1. List transfers")
        print("2. Create transfer")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_transfers()
            print(tabulate(rows, headers=["Transfer ID", "SKU", "From", "To", "Qty", "Status", "Send Date"], tablefmt="psql"))
        elif sub == "2":
            tid = validate_non_empty(input("Transfer ID: "), "Transfer ID")
            beid = validate_positive_int(input("Source Stock Balance EID: "), "Balance EID")
            sku = validate_non_empty(input("SKU: "), "SKU")
            src = validate_non_empty(input("Source Warehouse Code: "), "Source Code")
            dst = validate_non_empty(input("Destination Warehouse Code: "), "Destination Code")
            qty = validate_positive_decimal(input("Quantity: "), "Quantity")
            self.service.create_transfer(tid, beid, sku, src, dst, qty)
            print("Transfer created successfully.")

    def _reservations_menu(self) -> None:
        print("\n--- Reservations ---")
        print("1. List reservations")
        print("2. Create reservation")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_reservations()
            print(tabulate(rows, headers=["Res ID", "SKU", "Warehouse", "Order ID", "Qty", "State", "Expires"], tablefmt="psql"))
        elif sub == "2":
            rid = validate_non_empty(input("Reservation ID: "), "Reservation ID")
            sku = validate_non_empty(input("SKU: "), "SKU")
            wh = validate_non_empty(input("Warehouse Code: "), "Warehouse Code")
            oid = validate_non_empty(input("Order ID: "), "Order ID")
            qty = validate_positive_decimal(input("Quantity: "), "Quantity")
            self.service.create_reservation(rid, sku, wh, oid, qty)
            print("Reservation created successfully.")

    def _movements_menu(self) -> None:
        print("\n--- Stock Movements ---")
        print("1. List stock movements")
        print("2. Record stock movement")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_stock_movements()
            print(tabulate(rows, headers=["ID", "Balance EID", "Emp ID", "From", "To", "Type", "Qty", "Timestamp"], tablefmt="psql"))
        elif sub == "2":
            mid = validate_non_empty(input("Movement ID: "), "Movement ID")
            beid = validate_positive_int(input("Balance EID: "), "Balance EID")
            emp = input("Employee ID (or blank): ").strip() or None
            src = input("Source Warehouse Code (or blank): ").strip() or None
            dst = input("Destination Warehouse Code (or blank): ").strip() or None
            mtype = validate_choice(input("Movement Type (IN/OUT/TRANSFER/ADJUSTMENT/COUNT): "), ["IN", "OUT", "TRANSFER", "ADJUSTMENT", "COUNT"], "Movement Type")
            reason = validate_non_empty(input("Reason: "), "Reason")
            dtype = validate_choice(input("Document Type (PURCHASE_ORDER/SALES_ORDER/TRANSFER/RETURN/STOCKTAKE/ADJUSTMENT/RECEIPT/ISSUE): "), ["PURCHASE_ORDER", "SALES_ORDER", "TRANSFER", "RETURN", "STOCKTAKE", "ADJUSTMENT", "RECEIPT", "ISSUE"], "Document Type")
            qty = validate_positive_decimal(input("Quantity: "), "Quantity")
            self.service.record_stock_movement(mid, beid, emp, src, dst, mtype, reason, dtype, qty)
            print("Stock movement recorded successfully.")

    def _reports_menu(self) -> None:
        print("\n--- Inventory Queries & Reports ---")
        print("1. Stock balances")
        print("2. Low stock report (available <= ROP)")
        sub = input("Choice: ").strip()
        if sub == "1":
            rows = self.service.list_stock_balances()
            print(tabulate(rows, headers=["EID", "SKU", "Warehouse", "Qty", "On Hand", "Reserved", "Available", "In Transit", "ROP"], tablefmt="psql"))
        elif sub == "2":
            rows = self.service.low_stock_report()
            print(tabulate(rows, headers=["SKU", "Name", "Warehouse", "Available", "ROP"], tablefmt="psql"))
