use supply_chain_ops_db;


-- ========================================================================================================
-- procedure 1- safely placing order, using acid transaction and rollback
-- creating an order header and order line item directing firing the trigger if stock is 
-- negative or product id is invalid - everything rolls back
-- ========================================================================================================
delimiter $$

drop procedure if exists sp_place_customer_order$$

create procedure sp_place_customer_order(
	in p_customer_name VARCHAR(100),
    in p_customer_tier ENUM('Standard', 'Corporate', 'Enterprise'),
    in p_product_id INT,
    in p_quantity INT
)
BEGIN
	declare var_order_id INT; -- creating variables
    declare var_unit_price DECIMAL(10,2);
    
    -- catch any sql error
    declare exit handler for sqlexception
    begin
		rollback;
        select 'Transaction Failed: Insufficient Stock or Invalid Product ID. Order rolled back cleanly.' 
			as status_message;
	end;
    
    start transaction;
		-- fetching current selling price for the requested product from products inventory table
        select selling_price into var_unit_price
        from products_inventory
        where product_id = p_product_id
        for update; 
        
        -- create the order header
        insert into sales_orders(customer_name, customer_tier, order_status)
        values(p_customer_name, p_customer_tier, 'Confirmed');
        
        set var_order_id = last_insert_id();
        
        -- insert order line item (will fire trigger 1 -> deducting from stock on hand and updates order total)
        insert into sales_order_items (order_id, product_id, quantity, unit_price)
        values (var_order_id, p_product_id, p_quantity, p_quantity);
        
	COMMIT;
    
    select concat('SUCCESS: Order #', var_order_id, ' placed cleanly.') as status_message;

END$$


-- ========================================================================================================
-- procedure 2- updates the product inventory stock in hand for given sku, then updates the inventory log
-- by changing is_resolved as TRUE
-- ========================================================================================================
delimiter $$
drop procedure if exists sp_restock_product$$

create procedure sp_restock_product(
	in p_sku varchar(30),
    in p_added_units INT
)
BEGIN
	declare var_old_safe_updates tinyint default @@sql_safe_updates;
    
	update products_inventory
    -- add to stock on hand
    set stock_on_hand = stock_on_hand + p_added_units
    where sku = p_sku;

	set sql_safe_updates = 0;
    
    -- making is resolved as true where the stock on hand is now greater than reorder level 
  	update inventory_alerts_log
    set is_resolved = TRUE
    where sku = p_sku
		and is_resolved = FALSE
        and (select stock_on_hand from products_inventory where sku = p_sku) > reorder_level;
	
    set sql_safe_updates = var_old_safe_updates;
    
	select sku, product_name, stock_on_hand, reorder_level
    from products_inventory
    where sku = p_sku;
END$$

delimiter ;



