-- Answer all the questions below with basics SQL queries
-- don't forget to add a screenshot of the result from BigQuery directly in the basics/ folder

-- 1. What are the possible values of an order status?

SELECT DISTINCT order_status
FROM `olist_orders_dataset`
ORDER BY order_status;

-- 2. Who are the 5 last customers that purchased a DELIVERED order (order with status DELIVERED)?
-- print their customer_id, their unique_id, and city

SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_city
FROM `olist_orders_dataset` o
JOIN `olist_customers_dataset` c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
ORDER BY o.order_purchase_timestamp DESC
LIMIT 5;

-- 3. Add a column is_sp which returns 1 if the customer is from São Paulo and 0 otherwise

SELECT
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state,
    CASE
        WHEN customer_state = 'SP' THEN 1
        ELSE 0
    END AS is_sp
FROM `olist_customers_dataset`;

-- 4. add a new column: what's the product category associated to the order?

SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    p.product_category_name
FROM `olist_orders_dataset` o
JOIN `olist_order_items_dataset` oi
    ON o.order_id = oi.order_id
JOIN `olist_products_dataset` p
    ON oi.product_id = p.product_id;


    -- Combined: Orders with product categories AND customer location
SELECT
    o.order_id,
    c.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    CASE
        WHEN c.customer_state = 'SP' THEN 1
        ELSE 0
    END AS is_sp,
    o.order_status,
    o.order_purchase_timestamp,
    p.product_category_name
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id;
