-- UniStock Commercial Store Inventory System - Seed Data Script
-- Target Database: commercial_inventory (CockroachDB v23.1)
-- Idempotent: Uses ON CONFLICT DO NOTHING to avoid overwriting existing data.

INSERT INTO warehouse (code, name, fregination, number_of_employees, number_of_aisle, number_of_racks, gln, size_capacity, number_of_zones, number_of_bins, number_of_shelfs, street, city, country)
VALUES
  ('WH-CAI-01', 'Cairo Central Fulfillment', true, 45, 12, 60, '6221234567890', 15000.00, 4, 480, 240, '10th of Ramadan Industrial Zone', 'Cairo', 'Egypt'),
  ('WH-ALX-01', 'Alexandria Port Hub', false, 28, 8, 40, '6221234567891', 9500.00, 3, 320, 160, 'Borg El Arab Logistics Park', 'Alexandria', 'Egypt')
ON CONFLICT DO NOTHING;

INSERT INTO items (eid, sku, gtin, name, mesure_unit, storage_attribute, active_status, refrigeration, unit_price, category)
VALUES
  (1001, 'SKU-ELC-001', '06221000000011', 'Barcode Scanner Pro', 'piece', 'Dry Ambient', 'active', false, 125.50, 'Electronics'),
  (1002, 'SKU-FOD-002', '06221000000028', 'Organic Greek Yogurt 500g', 'pack', 'Chilled 2-4C', 'active', true, 4.75, 'Food'),
  (1003, 'SKU-BEV-003', '06221000000035', 'Sparkling Mineral Water 1L', 'carton', 'Cool Dry', 'active', false, 12.00, 'Beverages')
ON CONFLICT DO NOTHING;

INSERT INTO stock_balance (eid, sku, warehouse_code, quantity, on_hand, reversed, available, in_transit, damaged, rop, min_qty, max_qty)
VALUES
  (2001, 'SKU-ELC-001', 'WH-CAI-01', 100.000, 100.000, 10.000, 90.000, 0.000, 0.000, 20.000, 10.000, 500.000),
  (2002, 'SKU-FOD-002', 'WH-CAI-01', 250.000, 250.000, 25.000, 225.000, 50.000, 0.000, 60.000, 30.000, 600.000),
  (2003, 'SKU-BEV-003', 'WH-ALX-01', 400.000, 400.000, 0.000, 400.000, 0.000, 2.000, 80.000, 40.000, 1000.000)
ON CONFLICT DO NOTHING;

INSERT INTO customers (id, f_name, second_name, last_name, birthdate, email)
VALUES
  ('CUST-001', 'Ahmed', 'Hassan', 'Mahmoud', '1992-05-14', 'ahmed.mahmoud@example.com'),
  ('CUST-002', 'Sara', 'Ali', 'Ibrahim', '1995-11-22', 'sara.ibrahim@example.com')
ON CONFLICT DO NOTHING;

INSERT INTO channels (channel_id, channel_name)
VALUES
  ('CH-WEB', 'E-Commerce Web Store'),
  ('CH-POS', 'Retail Point of Sale')
ON CONFLICT DO NOTHING;

INSERT INTO channel_allocation (channel_id, sku, atp, safety_stock)
VALUES
  ('CH-WEB', 'SKU-ELC-001', 60.000, 10.000),
  ('CH-POS', 'SKU-FOD-002', 150.000, 20.000)
ON CONFLICT DO NOTHING;

INSERT INTO employees (eid, branch_code, first_name, second_name, last_name, position, dep_name, birthdate)
VALUES
  ('EMP-001', 'WH-CAI-01', 'Khaled', 'Moustafa', 'Nassar', 'Inventory Supervisor', 'Inventory Control', '1988-03-10'),
  ('EMP-002', 'WH-ALX-01', 'Nour', 'Eldin', 'Samy', 'Warehouse Coordinator', 'Shipping', '1994-07-19')
ON CONFLICT DO NOTHING;

INSERT INTO purchases_sales (order_id, customer_id, wh_code, channel_id, ordering_date, status, price)
VALUES
  ('ORD-2026-001', 'CUST-001', 'WH-CAI-01', 'CH-WEB', '2026-12-20', 'confirmed', 251.00),
  ('ORD-2026-002', 'CUST-002', 'WH-CAI-01', 'CH-POS', '2026-12-21', 'completed', 47.50)
ON CONFLICT DO NOTHING;

INSERT INTO order_lines (order_id, line_no, sku, ordered, recieved, unit_price)
VALUES
  ('ORD-2026-001', 1, 'SKU-ELC-001', 2.00, 2.00, 125.50),
  ('ORD-2026-002', 1, 'SKU-FOD-002', 10.00, 10.00, 4.75)
ON CONFLICT DO NOTHING;

INSERT INTO transfers (transfer_id, balance_eid, sku, source_code, destination_code, quantity, status, send_date, recieve_date)
VALUES
  ('TRF-2026-001', 2001, 'SKU-ELC-001', 'WH-CAI-01', 'WH-ALX-01', 15.000, 'in_transit', '2026-12-21 10:00:00', NULL)
ON CONFLICT DO NOTHING;

INSERT INTO reservations (res_id, sku, warehouse_code, order_id, quantity, state, expire_time)
VALUES
  ('RES-2026-001', 'SKU-ELC-001', 'WH-CAI-01', 'ORD-2026-001', 2.000, 'active', '2026-12-22 23:59:59')
ON CONFLICT DO NOTHING;

INSERT INTO returns (return_id, sku, order_id, quantity, reasons)
VALUES
  ('RET-2026-001', 'SKU-FOD-002', 'ORD-2026-002', 1.000, 'Damaged packaging on delivery')
ON CONFLICT DO NOTHING;

INSERT INTO inv_logs (error_id, source, retery_count, status, error_type)
VALUES
  (9001, 'POS_SYNC_WORKER', 0, 'resolved', 'NONE')
ON CONFLICT DO NOTHING;

INSERT INTO stock_movements (id, balance_eid, emp_id, source_code, distination_code, movement_type, reason, document_type, quantity, time_stamp)
VALUES
  ('MOV-2026-001', 2001, 'EMP-001', 'WH-CAI-01', 'WH-ALX-01', 'TRANSFER', 'Branch Replenishment', 'TRANSFER', 15.000, '2026-12-21 10:00:00')
ON CONFLICT DO NOTHING;

INSERT INTO movement_channel_impact (movement_id, channel_id, sku)
VALUES
  ('MOV-2026-001', 'CH-WEB', 'SKU-ELC-001')
ON CONFLICT DO NOTHING;

INSERT INTO channel_order_governance (channel_id, sku, order_id)
VALUES
  ('CH-WEB', 'SKU-ELC-001', 'ORD-2026-001')
ON CONFLICT DO NOTHING;

INSERT INTO order_stock_fulfillment (order_id, balance_eid)
VALUES
  ('ORD-2026-001', 2001)
ON CONFLICT DO NOTHING;
