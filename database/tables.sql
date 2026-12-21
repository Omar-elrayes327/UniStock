CREATE TABLE warehouse (
  code VARCHAR(32) PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  fregination BOOLEAN NOT NULL,
  number_of_employees INT NOT NULL,
  number_of_aisle INT NOT NULL,
  number_of_racks INT NOT NULL,
  gln VARCHAR(13),
  size_capacity NUMERIC(14,2),
  number_of_zones INT NOT NULL,
  number_of_bins INT NOT NULL,
  number_of_shelfs INT NOT NULL,
  street VARCHAR(200),
  city VARCHAR(100),
  country VARCHAR(100)
);

CREATE TABLE items (
  eid BIGINT PRIMARY KEY,
  sku VARCHAR(64) NOT NULL,
  gtin VARCHAR(14),
  name VARCHAR(200) NOT NULL,
  mesure_unit VARCHAR(32) NOT NULL,
  storage_attribute TEXT,
  active_status VARCHAR(20) NOT NULL,
  refrigeration BOOLEAN NOT NULL,
  unit_price NUMERIC(12,2) NOT NULL,
  category VARCHAR(100) NOT NULL
);

CREATE TABLE stock_balance (
  eid BIGINT PRIMARY KEY,
  sku VARCHAR(64) NOT NULL,
  warehouse_code VARCHAR(32) NOT NULL,
  quantity NUMERIC(14,3) NOT NULL,
  on_hand NUMERIC(14,3) NOT NULL,
  reversed NUMERIC(14,3) NOT NULL,
  available NUMERIC(14,3) NOT NULL,
  in_transit NUMERIC(14,3) NOT NULL,
  damaged NUMERIC(14,3) NOT NULL,
  rop NUMERIC(14,3) NOT NULL,
  min_qty NUMERIC(14,3) NOT NULL,
  max_qty NUMERIC(14,3) NOT NULL
);

CREATE TABLE customers (
  id VARCHAR(32) PRIMARY KEY,
  f_name VARCHAR(80) NOT NULL,
  second_name VARCHAR(80),
  last_name VARCHAR(80) NOT NULL,
  birthdate DATE,
  email VARCHAR(255)
);

CREATE TABLE channels (
  channel_id VARCHAR(32) PRIMARY KEY,
  channel_name VARCHAR(100) NOT NULL
);

CREATE TABLE channel_allocation (
  channel_id VARCHAR(32) NOT NULL,
  sku VARCHAR(64) NOT NULL,
  atp NUMERIC(14,3) NOT NULL,
  safety_stock NUMERIC(14,3) NOT NULL,
  PRIMARY KEY (channel_id, sku)
);

CREATE TABLE employees (
  eid VARCHAR(32) PRIMARY KEY,
  branch_code VARCHAR(32) NOT NULL,
  first_name VARCHAR(80) NOT NULL,
  second_name VARCHAR(80),
  last_name VARCHAR(80) NOT NULL,
  position VARCHAR(100) NOT NULL,
  dep_name VARCHAR(100) NOT NULL,
  birthdate DATE NOT NULL
);

CREATE TABLE purchases_sales (
  order_id VARCHAR(64) PRIMARY KEY,
  customer_id VARCHAR(32),
  wh_code VARCHAR(32) NOT NULL,
  channel_id VARCHAR(32),
  ordering_date DATE NOT NULL,
  status VARCHAR(32) NOT NULL,
  price NUMERIC(14,2) NOT NULL
);

CREATE TABLE order_lines (
  order_id VARCHAR(64) NOT NULL,
  line_no INT NOT NULL,
  sku VARCHAR(64) NOT NULL,
  ordered NUMERIC(14,2) NOT NULL,
  recieved NUMERIC(14,2) NOT NULL,
  unit_price NUMERIC(12,2) NOT NULL,
  PRIMARY KEY (order_id, line_no)
);

CREATE TABLE transfers (
  transfer_id VARCHAR(64) PRIMARY KEY,
  balance_eid BIGINT NOT NULL,
  sku VARCHAR(64) NOT NULL,
  source_code VARCHAR(32) NOT NULL,
  destination_code VARCHAR(32) NOT NULL,
  quantity NUMERIC(14,3) NOT NULL,
  status VARCHAR(20) NOT NULL,
  send_date TIMESTAMP NOT NULL,
  recieve_date TIMESTAMP
);

CREATE TABLE reservations (
  res_id VARCHAR(64) PRIMARY KEY,
  sku VARCHAR(64) NOT NULL,
  warehouse_code VARCHAR(32) NOT NULL,
  order_id VARCHAR(64) NOT NULL,
  quantity NUMERIC(14,3) NOT NULL,
  state VARCHAR(20) NOT NULL,
  expire_time TIMESTAMP NOT NULL
);

CREATE TABLE returns (
  return_id VARCHAR(64) PRIMARY KEY,
  sku VARCHAR(64) NOT NULL,
  order_id VARCHAR(64) NOT NULL,
  quantity NUMERIC(14,3) NOT NULL,
  reasons TEXT NOT NULL
);

CREATE TABLE inv_logs (
  error_id BIGINT PRIMARY KEY,
  source VARCHAR(100) NOT NULL,
  retery_count INT NOT NULL,
  status VARCHAR(32) NOT NULL,
  error_type VARCHAR(100)
);

CREATE TABLE stock_movements (
  id VARCHAR(64) PRIMARY KEY,
  balance_eid BIGINT NOT NULL,
  emp_id VARCHAR(32),
  source_code VARCHAR(32),
  distination_code VARCHAR(32),
  movement_type VARCHAR(32) NOT NULL,
  reason VARCHAR(100),
  document_type VARCHAR(64),
  quantity NUMERIC(14,3) NOT NULL,
  time_stamp TIMESTAMP NOT NULL
);

CREATE TABLE movement_channel_impact (
  movement_id VARCHAR(64) NOT NULL,
  channel_id VARCHAR(32) NOT NULL,
  sku VARCHAR(64) NOT NULL,
  PRIMARY KEY (movement_id, channel_id, sku)
);

CREATE TABLE channel_order_governance (
  channel_id VARCHAR(32) NOT NULL,
  sku VARCHAR(64) NOT NULL,
  order_id VARCHAR(64) NOT NULL,
  PRIMARY KEY (channel_id, sku, order_id)
);

CREATE TABLE order_stock_fulfillment (
  order_id VARCHAR(64) NOT NULL,
  balance_eid BIGINT NOT NULL,
  PRIMARY KEY (order_id, balance_eid)
);