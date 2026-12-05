
-- ==================== 
-- 1. testing triggers 
-- ====================

insert into sales_orders (customer_name, customer_tier) values ('Tata digital systems', 'Enterprise');
select * from sales_orders;

-- start trg_after_order_item_insert -> changes the stock on hand in product inventory table to 25-12=13
-- here the product id to insert is 1 which is 27-Inch 4K IPS Monitor with 25 stock on hand and 15 order level
insert into sales_order_items (order_id, product_id, quantity, unit_price) values (1, 1, 12, 329.99); 
select * from sales_order_items ;

-- check if stock on hand is changed 25 - 12 = 13 is the new stock on hand 
select * from products_inventory; 

-- check order_total is updated in sales_orders
select * from sales_orders;

-- this 13 new stock on hand triggers the 2nd trigger that is insert into alert logs
select * from inventory_alerts_log; -- check if inserted

update products_inventory set selling_price = 94.99 where sku = 'SKU-1002';
-- check price_audit_log 
select * from price_audit_log;

-- verify
select product_id, sku, stock_on_hand, reorder_level from products_inventory
where product_id in (1,2);


-- ==========================
-- 2. calling the procedures
-- ==========================

-- placing valid orders first- product id 2 has 40 in stock so placing 10 orders will cause no issues
call sp_place_customer_order('Infosys bpm ltd','Enterprise',2, 10);

call sp_place_customer_order('Reliance Retail', 'Corporate', 4, 15);
call sp_place_customer_order('Aarav Sharma', 'Standard', 3, 5);
call sp_place_customer_order('Wipro Digital', 'Corporate', 6, 4);

-- placing order with quantity as 999 to test acid rollback
call sp_place_customer_order('ABC Retail','Standard',1, 999);

select * from sales_orders;
delete from sales_orders where order_id >= 2;

select * from inventory_alerts_log;
-- restock for the sku 1001 
call sp_restock_product('SKU-1001', 30);
