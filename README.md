# Supply-Chain-Ops-Engine (MySQL)

## Project Overview
A normalized **3NF relational database and operational automation engine** built in **MySQL** for a B2B/B2C electronics supply chain (`supply_chain_ops_db`). 

Unlike static analytical reporting projects, this project demonstrates **backend database engineering and transactional integrity (OLTP)**. All stock deductions, low-stock threshold alerts, price-change compliance logging, and atomic order rollbacks are imposed directly at the database using **Constraints, Triggers, and ACID Stored Procedures**.

---

## Tech Stack & Core Database Concepts
* **Database Engine:** MySQL 8.0+
* **Modeling & Profiling:** MySQL Workbench (Reverse Engineer ERD, Schema Constraints, Safe Update Handling)
* **Database Programming:** `AFTER INSERT` / `BEFORE UPDATE` / `AFTER UPDATE` Triggers, Parameterized Stored Procedures (`IN` parameters), `START TRANSACTION` / `COMMIT` / `ROLLBACK`, `FOR UPDATE` row locking, and `DECLARE EXIT HANDLER FOR SQLEXCEPTION`

---

## Database Schema & 3NF Architecture
![Supply Chain ERD](assets/erd_supply_chain.png)

### Core Relational Tables
* **`suppliers` & `warehouses`:** Normalized master lookup tables storing vendor lead times, reliability ratings (`0.00–5.00`), and regional hub capacities across Mumbai, Bengaluru, and Gurugram.
* **`products_inventory`:** Central inventory table enforcing strict business rules via `CHECK (stock_on_hand >= 0)` (preventing negative inventory) and `CONSTRAINT chk_margin CHECK (selling_price >= unit_cost)` (protecting profit margins).
* **`sales_orders` & `sales_order_items`:** Parent-child transactional tables utilizing `ENUM` status controls and `ON DELETE CASCADE` on line items to maintain referential integrity.
* **`inventory_alerts_log` & `price_audit_log`:** Append-only system audit tables populated exclusively by database triggers.

---

## Event-Driven Automation & ACID Transactions

### 1. Chained Database Triggers (`02_triggers_and_audit.sql`)
* **Automatic Stock Deduction (`trg_after_order_item_insert`):** Fires `AFTER INSERT` on `sales_order_items` to deduct ordered quantities from `products_inventory` and recalculate `order_total` in `sales_orders`.
* **Threshold-Crossing Low-Stock Alerts (`trg_after_inventory_update`):** Fires `AFTER UPDATE` on `products_inventory`, logging a warning in `inventory_alerts_log` only at the exact moment `stock_on_hand` drops to or below `reorder_level` (preventing duplicate alert spam).

![Inventory Alerts Log](assets/inventory_alerts_log.png)

* **Price Compliance Audit Trail (`trg_before_price_update`):** Fires `BEFORE UPDATE` on `products_inventory` to record `OLD.selling_price`, `NEW.selling_price`, and the active session `USER()` whenever a product price changes.

![Price audit Log](assets/price_audit_log.png)

### 2. Atomic Stored Procedures (`03_stored_procedures.sql`)
* **Safe Order Execution (`sp_place_customer_order`):** Wraps order header creation, line-item insertion, and inventory deduction inside an explicit `START TRANSACTION` block with `SELECT ... FOR UPDATE` row-level locking to prevent overselling under concurrent requests. If an order exceeds available stock (violating the `CHECK` constraint), `DECLARE EXIT HANDLER FOR SQLEXCEPTION` triggers an automatic `ROLLBACK`, leaving zero orphaned order headers.
* **Automated Restock & Alert Resolution (`sp_restock_product`):** Replenishes SKU stock levels and resolves matching open alerts in `inventory_alerts_log` while safely preserving session `@@SQL_SAFE_UPDATES` settings.

---

## Repository Structure
```text
Supply-Chain_Ops-Engine/
├── assets/
│   ├── erd_supply_chain.png
│   └── inventory_alerts_log.png
│   └── price_audit_log.png
├── sql_scripts/
│   ├── 01_schema_and_seed.sql
│   ├── 02_triggers_and_audit.sql
│   ├── 03_stored_procedures.sql
│   └── 04_simulation_and_tests.sql
└── README.md
```

---

## How to Reproduce Locally
1. Open **MySQL Workbench** and connect to your local MySQL 8.0+ server.
2. Run `sql_scripts/01_schema_and_seed.sql` to create `supply_chain_ops_db`, enforce 3NF constraints, and load baseline suppliers, warehouses, and products.
3. Run `sql_scripts/02_triggers_and_audit.sql` to attach the three automated inventory and audit triggers.
4. Run `sql_scripts/03_stored_procedures.sql` to compile the transactional stored procedures.
5. Run `sql_scripts/04_simulation_and_tests.sql` to simulate multi-tier customer orders, verify low-stock alert triggers, test an insufficient-stock `ROLLBACK`, and inspect the final reporting views.
