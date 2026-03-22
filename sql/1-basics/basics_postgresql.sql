-- ================================================================
-- BASIC SQL QUERIES - PostgreSQL Version
-- ================================================================
-- Answer all the questions below with basic SQL queries
-- Run these queries after loading the Olist database in PostgreSQL
-- ================================================================

-- 1. What are the possible values of an order status?

SELECT DISTINCT order_status
FROM orders
ORDER BY order_status;

-- ================================================================

-- 2. Who are the 5 last customers that purchased a DELIVERED order (order with status DELIVERED)?
-- print their customer_id, their unique_id, and city

SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_city
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
ORDER BY o.order_purchase_timestamp DESC
LIMIT 5;

-- ================================================================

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
FROM customers;

-- ================================================================

-- 4. add a new column: what's the product category associated to the order?

SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    p.product_category_name,
    pct.product_category_name_english
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN products p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct
    ON p.product_category_name = pct.product_category_name;

-- ================================================================
-- ADDITIONAL QUERIES (Bonus)
-- ================================================================

-- Show count of orders per status
SELECT
    order_status,
    COUNT(*) as order_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 2) as percentage
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- Show top 10 cities by customer count
SELECT
    customer_city,
    customer_state,
    COUNT(*) as customer_count
FROM customers
GROUP BY customer_city, customer_state
ORDER BY customer_count DESC
LIMIT 10;

-- Show São Paulo vs non-São Paulo customer distribution
SELECT
    CASE
        WHEN customer_state = 'SP' THEN 'São Paulo'
        ELSE 'Other States'
    END AS region,
    COUNT(*) as customer_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM customers), 2) as percentage
FROM customers
GROUP BY region
ORDER BY customer_count DESC;

-- Show top 10 product categories with English translation
SELECT
    p.product_category_name,
    pct.product_category_name_english,
    COUNT(DISTINCT oi.order_id) as order_count,
    COUNT(*) as item_count,
    ROUND(AVG(oi.price), 2) as avg_price
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct
    ON p.product_category_name = pct.product_category_name
GROUP BY p.product_category_name, pct.product_category_name_english
ORDER BY order_count DESC
LIMIT 10;
