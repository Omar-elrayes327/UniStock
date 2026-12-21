-- Items
ALTER TABLE items
  ADD CONSTRAINT chk_items_mesure_unit
    CHECK (mesure_unit IN ('kg', 'g', 'mg', 'litre', 'ml', 'piece', 'box', 'pack', 'carton', 'meter', 'cm')),
  ADD CONSTRAINT chk_items_active_status
    CHECK (active_status IN ('active', 'inactive', 'discontinued', 'new', 'blocked')),
  ADD CONSTRAINT chk_items_category
    CHECK (category IN (
      'Food', 'Vegetables', 'Fruits', 'Beverages', 'Cosmetics',
      'Pharmaceuticals', 'Electronics', 'Clothing', 'Furniture',
      'Cleaning Supplies', 'Personal Care', 'Packaging', 'Other'
    )),
  ADD CONSTRAINT chk_items_unit_price_nonneg
    CHECK (unit_price >= 0);

-- UNCONFIRMED: Enable only after confirming items.storage_attribute holds condition codes (not free-text dimensions/weight)
-- ALTER TABLE items
--   ADD CONSTRAINT chk_items_storage_attribute
--     CHECK (storage_attribute IS NULL OR storage_attribute IN (
--       'AMBIENT', 'CHILLED', 'FROZEN', 'DRY', 'CLIMATE_CONTROLLED',
--       'HAZARDOUS', 'FRAGILE', 'LIGHT_SENSITIVE'
--     ));

-- Employees
ALTER TABLE employees
  ADD CONSTRAINT chk_employees_dep_name
    CHECK (dep_name IN (
      'Receiving', 'Storage', 'Inventory Control', 'Picking',
      'Packing', 'Shipping', 'Returns', 'Administration'
    ));

-- Purchases & Sales
ALTER TABLE purchases_sales
  ADD CONSTRAINT chk_purchases_sales_status
    CHECK (status IN (
      'draft', 'pending', 'confirmed', 'partially_received', 'received',
      'allocated', 'shipped', 'delivered', 'completed', 'cancelled', 'closed'
    )),
  ADD CONSTRAINT chk_purchases_sales_price_nonneg
    CHECK (price >= 0);

-- Order Lines
ALTER TABLE order_lines
  ADD CONSTRAINT chk_order_lines_line_no_pos
    CHECK (line_no > 0),
  ADD CONSTRAINT chk_order_lines_ordered_pos
    CHECK (ordered > 0),
  ADD CONSTRAINT chk_order_lines_recieved_nonneg
    CHECK (recieved >= 0),
  ADD CONSTRAINT chk_order_lines_unit_price_nonneg
    CHECK (unit_price >= 0);

-- Transfers
ALTER TABLE transfers
  ADD CONSTRAINT chk_transfers_status
    CHECK (status IN ('requested', 'shipped', 'in_transit', 'received', 'cancelled')),
  ADD CONSTRAINT chk_transfers_quantity_pos
    CHECK (quantity > 0),
  ADD CONSTRAINT chk_transfers_distinct_warehouses
    CHECK (source_code <> destination_code),
  ADD CONSTRAINT chk_transfers_recieve_date_rule
    CHECK (
      (status = 'received' AND recieve_date IS NOT NULL AND recieve_date >= send_date)
      OR (status <> 'received' AND recieve_date IS NULL)
    );

-- Reservations
ALTER TABLE reservations
  ADD CONSTRAINT chk_reservations_state
    CHECK (state IN ('active', 'partially_allocated', 'fulfilled', 'expired', 'cancelled', 'released')),
  ADD CONSTRAINT chk_reservations_quantity_pos
    CHECK (quantity > 0);

-- Stock Movements
ALTER TABLE stock_movements
  ADD CONSTRAINT chk_stock_movements_movement_type
    CHECK (movement_type IN ('IN', 'OUT', 'TRANSFER', 'ADJUSTMENT', 'COUNT')),
  ADD CONSTRAINT chk_stock_movements_document_type
    CHECK (document_type IS NULL OR document_type IN (
      'PURCHASE_ORDER', 'SALES_ORDER', 'TRANSFER', 'RETURN',
      'STOCKTAKE', 'ADJUSTMENT', 'RECEIPT', 'ISSUE'
    )),
  ADD CONSTRAINT chk_stock_movements_quantity_nonzero
    CHECK (quantity <> 0);

-- Stock Balance (non-negative rule from PDF: "A balance may not go below zero unless explicitly allowed.")
ALTER TABLE stock_balance
  ADD CONSTRAINT chk_stock_balance_nonneg
    CHECK (
      quantity >= 0 AND on_hand >= 0 AND reversed >= 0
      AND available >= 0 AND in_transit >= 0 AND damaged >= 0
      AND rop >= 0 AND min_qty >= 0 AND max_qty >= 0
    ),
  ADD CONSTRAINT chk_stock_balance_min_max
    CHECK (max_qty >= min_qty);

-- Warehouse counts & capacity
ALTER TABLE warehouse
  ADD CONSTRAINT chk_warehouse_counts_nonneg
    CHECK (
      number_of_employees >= 0 AND number_of_aisle >= 0
      AND number_of_racks >= 0 AND number_of_zones >= 0
      AND number_of_bins >= 0 AND number_of_shelfs >= 0
    ),
  ADD CONSTRAINT chk_warehouse_capacity_nonneg
    CHECK (size_capacity IS NULL OR size_capacity >= 0);

-- Channel Allocation
ALTER TABLE channel_allocation
  ADD CONSTRAINT chk_channel_allocation_nonneg
    CHECK (atp >= 0 AND safety_stock >= 0);

-- Returns
ALTER TABLE returns
  ADD CONSTRAINT chk_returns_quantity_pos
    CHECK (quantity > 0);

-- Integration Logs
ALTER TABLE inv_logs
  ADD CONSTRAINT chk_inv_logs_retery_count_nonneg
    CHECK (retery_count >= 0);