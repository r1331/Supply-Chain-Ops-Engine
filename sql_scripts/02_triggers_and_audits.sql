use supply_chain_ops_db;

-- ===============================================================================================================
-- 1. inserting items that were purchased and then deducting the quantity from inventory and calculating order total
-- fires when new row is inserted in sales_order_items
-- ===============================================================================================================

delimiter $$

drop trigger if exists trg_after_order_item_insert$$

create trigger trg_after_order_item_insert
after insert on sales_order_items
for each row
begin
	-- deduct item purchased quantity(sales order items) from stock on hand(products_inventory)
    update products_inventory
    set stock_on_hand = stock_on_hand - new.quantity
    where product_id = new.product_id;
    
    -- recalculate and update the parent order's total amount
    update sales_orders
    set order_total = order_total + (new.quantity * new.unit_price)
    where order_id = new.order_id;
end$$


-- =============================================================================================================
-- 2. low stock alert triggers
-- fires when stock on hand is updated in products inventory
-- =============================================================================================================

drop trigger if exists trg_after_inventory_update$$

create trigger trg_after_inventory_update
after update on products_inventory
for each row
begin
	-- check if stock dropped to or below the reorder threshold
    -- 13 <= 15 and 25 > 15
    if new.stock_on_hand <= new.reorder_level and old.stock_on_hand > new.reorder_level then
		insert into inventory_alerts_log(
			product_id, sku, remaining_stock, reorder_level, alert_message
		)
        values (
			new.product_id,
            new.sku,
            new.stock_on_hand,
            new.reorder_level,
            concat('low stock warning: ', new.product_name, 
					' dropped to', new.stock_on_hand, ' units (Threshold: ', new.reorder_level, ').')
			);
	end if;
end$$


-- =============================================================================================================
-- 3. when price is changed by any user
-- fires before a product's selling price is updated
-- ===========================================================================================================
drop trigger if exists trg_before_price_update$$

create trigger trg_before_price_update
before update on products_inventory
for each row 
begin
	-- when selling price is updated the audit_log is updated with which user has made changes
    if new.selling_price <> old.selling_price then
		insert into price_audit_log(
			product_id, old_price, new_price, changed_by
        )
		values (
			old.product_id,
            old.selling_price,
            new.selling_price,
            USER() -- who made the change
        );
	end if;
end$$

delimiter ;

