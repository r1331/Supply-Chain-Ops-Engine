-- 01: Normalized schema (3NF) & Seed data

drop database if exists supply_chain_ops_db;
create database supply_chain_ops_db;
Use supply_chain_ops_db;

-- 1. SUPPLIERS TABLE
CREATE TABLE suppliers (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_name VARCHAR(100) NOT NULL,
    contact_email VARCHAR(100) UNIQUE NOT NULL,
    lead_time_days INT NOT NULL CHECK (lead_time_days > 0),
    reliability_score DECIMAL(3, 2) CHECK (reliability_score BETWEEN 0.00 AND 5.00),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. WAREHOUSES TABLE
CREATE TABLE warehouses (
    warehouse_id INT AUTO_INCREMENT PRIMARY KEY,
    warehouse_code VARCHAR(10) UNIQUE NOT NULL,
    city VARCHAR(50) NOT NULL,
    region VARCHAR(50) NOT NULL,
    max_capacity_units INT NOT NULL CHECK (max_capacity_units > 0)
);

-- 3. PRODUCTS & INVENTORY TABLE
CREATE TABLE products_inventory (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    sku VARCHAR(30) UNIQUE NOT NULL,
    product_name VARCHAR(120) NOT NULL,
    category VARCHAR(50) NOT NULL,
    supplier_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    unit_cost DECIMAL(10, 2) NOT NULL CHECK (unit_cost > 0),
    selling_price DECIMAL(10, 2) NOT NULL,
    stock_on_hand INT NOT NULL DEFAULT 0 CHECK (stock_on_hand >= 0),
    reorder_level INT NOT NULL DEFAULT 15 CHECK (reorder_level >= 0),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_margin CHECK (selling_price >= unit_cost),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id)
);

-- 4. CUSTOMER ORDERS HEADER
CREATE TABLE sales_orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    customer_tier ENUM('Standard', 'Corporate', 'Enterprise') DEFAULT 'Standard',
    order_status ENUM('Pending', 'Confirmed', 'Shipped', 'Cancelled') DEFAULT 'Confirmed',
    order_total DECIMAL(12, 2) DEFAULT 0.00,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 5. ORDER LINE ITEMS
CREATE TABLE sales_order_items (
    line_item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES sales_orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products_inventory(product_id)
);

-- 6. AUTOMATED AUDIT & LOW-STOCK ALERT LOGS (Populated by Triggers)
CREATE TABLE inventory_alerts_log (
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    sku VARCHAR(30) NOT NULL,
    remaining_stock INT NOT NULL,
    reorder_level INT NOT NULL,
    alert_message VARCHAR(255) NOT NULL,
    is_resolved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE price_audit_log (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    old_price DECIMAL(10, 2) NOT NULL,
    new_price DECIMAL(10, 2) NOT NULL,
    changed_by VARCHAR(100),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

set foreign_key_checks = 0;
truncate products_inventory;
truncate suppliers;
truncate warehouses;
truncate inventory_alerts_log;
truncate price_audit_log;
truncate sales_order_items;
truncate sales_orders;
set foreign_key_checks = 1;

-- insert data

INSERT INTO suppliers (supplier_name, contact_email, lead_time_days, reliability_score) VALUES
('Apex Semiconductor Ltd', 'orders@yahoo.com', 5, 4.85),
('zenith Peripherals Corp', 'supply@yahoo.com', 8, 4.40),
('NovaDisplay Technologies', 'sales@yahoo.com', 12, 4.10),
('CorePower Batteries Inc', 'logistics@yahoo.com', 4, 4.92);

select * from suppliers;

INSERT INTO warehouses (warehouse_code, city, region, max_capacity_units) VALUES
('WH-MUM-01', 'Mumbai', 'West', 50000),
('WH-BLR-02', 'Bengaluru', 'South', 65000),
('WH-DEL-03', 'Gurugram', 'North', 45000);

select * from warehouses;

INSERT INTO products_inventory (sku, product_name, category, supplier_id, warehouse_id, unit_cost, selling_price, stock_on_hand, reorder_level) VALUES
('SKU-1001', '27-Inch 4K IPS Monitor', 'Monitors', 3, 2, 210.00, 329.99, 25, 15),
('SKU-1002', 'Mechanical Tactile Keyboard', 'Peripherals', 2, 1, 45.00, 89.99, 40, 20),
('SKU-1003', 'USB-C 100W GaN Charger', 'Power', 4, 1, 18.50, 39.99, 18, 15),
('SKU-1004', 'NVMe 1TB Gen4 SSD', 'Storage', 1, 2, 52.00, 94.99, 30, 12),
('SKU-1005', 'Wireless Ergonomic Mouse', 'Peripherals', 2, 3, 22.00, 49.99, 14, 15),
('SKU-1006', 'Thunderbolt 4 Docking Station', 'Accessories', 1, 2, 110.00, 189.99, 10, 8);

select * from products_inventory;
