-- Supporting FK & query-path indexes (CockroachDB v23.1)
CREATE INDEX idx_stock_balance_wh ON stock_balance (warehouse_code);
CREATE INDEX idx_employees_branch ON employees (branch_code);
CREATE INDEX idx_purchases_sales_customer ON purchases_sales (customer_id);
CREATE INDEX idx_purchases_sales_wh ON purchases_sales (wh_code);
CREATE INDEX idx_purchases_sales_channel ON purchases_sales (channel_id);
CREATE INDEX idx_purchases_sales_status_date ON purchases_sales (status, ordering_date);
CREATE INDEX idx_order_lines_sku ON order_lines (sku);
CREATE INDEX idx_transfers_source_status ON transfers (source_code, status);
CREATE INDEX idx_transfers_dest_status ON transfers (destination_code, status);
CREATE INDEX idx_transfers_sku ON transfers (sku);
CREATE INDEX idx_reservations_sku_wh ON reservations (sku, warehouse_code);
CREATE INDEX idx_reservations_order ON reservations (order_id);
CREATE INDEX idx_reservations_state_expiry ON reservations (state, expire_time);
CREATE INDEX idx_returns_order ON returns (order_id);
CREATE INDEX idx_returns_sku ON returns (sku);
CREATE INDEX idx_stock_movements_balance_ts ON stock_movements (balance_eid, time_stamp DESC);
CREATE INDEX idx_stock_movements_emp ON stock_movements (emp_id);
CREATE INDEX idx_stock_movements_type_ts ON stock_movements (movement_type, time_stamp DESC);

-- Views annotated on the ERD
CREATE VIEW v_customers_with_age AS
SELECT
  id, f_name, second_name, last_name, birthdate, email,
  (EXTRACT(YEAR FROM current_date())::INT - EXTRACT(YEAR FROM birthdate)::INT
    - CASE WHEN (EXTRACT(MONTH FROM current_date()), EXTRACT(DAY FROM current_date()))
              < (EXTRACT(MONTH FROM birthdate), EXTRACT(DAY FROM birthdate))
           THEN 1 ELSE 0 END) AS age
FROM customers;

CREATE VIEW v_employees_with_age AS
SELECT
  eid, branch_code, first_name, second_name, last_name, position, dep_name, birthdate,
  (EXTRACT(YEAR FROM current_date())::INT - EXTRACT(YEAR FROM birthdate)::INT
    - CASE WHEN (EXTRACT(MONTH FROM current_date()), EXTRACT(DAY FROM current_date()))
              < (EXTRACT(MONTH FROM birthdate), EXTRACT(DAY FROM birthdate))
           THEN 1 ELSE 0 END) AS age
FROM employees;

CREATE VIEW v_orders_summary AS
SELECT
  ps.order_id, ps.customer_id, ps.wh_code, ps.channel_id,
  ps.ordering_date, ps.status, ps.price,
  COALESCE(SUM(ol.ordered), 0) AS total_ordered,
  COALESCE(SUM(ol.recieved), 0) AS total_recieved
FROM purchases_sales ps
LEFT JOIN order_lines ol ON ol.order_id = ps.order_id
GROUP BY ps.order_id, ps.customer_id, ps.wh_code, ps.channel_id,
         ps.ordering_date, ps.status, ps.price;

CREATE VIEW v_returns_detail AS
SELECT
  r.return_id, r.sku, i.name AS item_name, r.order_id, r.quantity, r.reasons
FROM returns r
JOIN items i ON i.sku = r.sku;

CREATE VIEW v_stock_movements_detail AS
SELECT
  sm.id, sm.balance_eid, sb.sku AS item_sku, i.name AS item_name,
  sm.emp_id, sm.source_code, sm.distination_code,
  sm.movement_type, sm.reason, sm.document_type, sm.quantity, sm.time_stamp
FROM stock_movements sm
JOIN stock_balance sb ON sb.eid = sm.balance_eid
JOIN items i ON i.sku = sb.sku;