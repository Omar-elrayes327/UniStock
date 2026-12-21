-- 1. UNIQUE constraints (must precede FKs that reference non-PK columns)
ALTER TABLE warehouse
  ADD CONSTRAINT uq_warehouse_gln UNIQUE (gln);

ALTER TABLE items
  ADD CONSTRAINT uq_items_sku UNIQUE (sku),
  ADD CONSTRAINT uq_items_gtin UNIQUE (gtin);

ALTER TABLE stock_balance
  ADD CONSTRAINT uq_stock_balance_sku_wh UNIQUE (sku, warehouse_code);

ALTER TABLE customers
  ADD CONSTRAINT uq_customers_email UNIQUE (email);

ALTER TABLE channels
  ADD CONSTRAINT uq_channels_channel_name UNIQUE (channel_name);

ALTER TABLE order_lines
  ADD CONSTRAINT uq_order_lines_order_sku UNIQUE (order_id, sku);

-- 2. FOREIGN KEY constraints (matching ERD relationships R1–R24b)
ALTER TABLE employees
  ADD CONSTRAINT fk_employees_branch_code
    FOREIGN KEY (branch_code) REFERENCES warehouse (code);

ALTER TABLE stock_balance
  ADD CONSTRAINT fk_stock_balance_warehouse_code
    FOREIGN KEY (warehouse_code) REFERENCES warehouse (code),
  ADD CONSTRAINT fk_stock_balance_sku
    FOREIGN KEY (sku) REFERENCES items (sku);

ALTER TABLE channel_allocation
  ADD CONSTRAINT fk_channel_allocation_channel_id
    FOREIGN KEY (channel_id) REFERENCES channels (channel_id),
  ADD CONSTRAINT fk_channel_allocation_sku
    FOREIGN KEY (sku) REFERENCES items (sku);

ALTER TABLE purchases_sales
  ADD CONSTRAINT fk_purchases_sales_customer_id
    FOREIGN KEY (customer_id) REFERENCES customers (id),
  ADD CONSTRAINT fk_purchases_sales_wh_code
    FOREIGN KEY (wh_code) REFERENCES warehouse (code),
  ADD CONSTRAINT fk_purchases_sales_channel_id
    FOREIGN KEY (channel_id) REFERENCES channels (channel_id);

ALTER TABLE order_lines
  ADD CONSTRAINT fk_order_lines_order_id
    FOREIGN KEY (order_id) REFERENCES purchases_sales (order_id),
  ADD CONSTRAINT fk_order_lines_sku
    FOREIGN KEY (sku) REFERENCES items (sku);

ALTER TABLE transfers
  ADD CONSTRAINT fk_transfers_balance_eid
    FOREIGN KEY (balance_eid) REFERENCES stock_balance (eid),
  ADD CONSTRAINT fk_transfers_sku
    FOREIGN KEY (sku) REFERENCES items (sku),
  ADD CONSTRAINT fk_transfers_source_code
    FOREIGN KEY (source_code) REFERENCES warehouse (code),
  ADD CONSTRAINT fk_transfers_destination_code
    FOREIGN KEY (destination_code) REFERENCES warehouse (code);

ALTER TABLE reservations
  ADD CONSTRAINT fk_reservations_sku
    FOREIGN KEY (sku) REFERENCES items (sku),
  ADD CONSTRAINT fk_reservations_warehouse_code
    FOREIGN KEY (warehouse_code) REFERENCES warehouse (code),
  ADD CONSTRAINT fk_reservations_order_id
    FOREIGN KEY (order_id) REFERENCES purchases_sales (order_id);

ALTER TABLE returns
  ADD CONSTRAINT fk_returns_sku
    FOREIGN KEY (sku) REFERENCES items (sku),
  ADD CONSTRAINT fk_returns_order_id
    FOREIGN KEY (order_id) REFERENCES purchases_sales (order_id);

ALTER TABLE stock_movements
  ADD CONSTRAINT fk_stock_movements_balance_eid
    FOREIGN KEY (balance_eid) REFERENCES stock_balance (eid),
  ADD CONSTRAINT fk_stock_movements_emp_id
    FOREIGN KEY (emp_id) REFERENCES employees (eid),
  ADD CONSTRAINT fk_stock_movements_source_code
    FOREIGN KEY (source_code) REFERENCES warehouse (code),
  ADD CONSTRAINT fk_stock_movements_distination_code
    FOREIGN KEY (distination_code) REFERENCES warehouse (code);

ALTER TABLE movement_channel_impact
  ADD CONSTRAINT fk_mci_movement_id
    FOREIGN KEY (movement_id) REFERENCES stock_movements (id),
  ADD CONSTRAINT fk_mci_channel_alloc
    FOREIGN KEY (channel_id, sku) REFERENCES channel_allocation (channel_id, sku);

ALTER TABLE channel_order_governance
  ADD CONSTRAINT fk_cog_channel_alloc
    FOREIGN KEY (channel_id, sku) REFERENCES channel_allocation (channel_id, sku),
  ADD CONSTRAINT fk_cog_order_id
    FOREIGN KEY (order_id) REFERENCES purchases_sales (order_id);

ALTER TABLE order_stock_fulfillment
  ADD CONSTRAINT fk_osf_order_id
    FOREIGN KEY (order_id) REFERENCES purchases_sales (order_id),
  ADD CONSTRAINT fk_osf_balance_eid
    FOREIGN KEY (balance_eid) REFERENCES stock_balance (eid);

-- 3. CHECK constraints: execute the ALTER TABLE block from Section 3 here.