-- ================================================================
-- AGGREGATE SQL QUERIES - PostgreSQL Version
-- ================================================================
-- Answer all the questions below with aggregate SQL queries
-- Run these queries after loading the Olist database in PostgreSQL
-- ================================================================

-- 1. What was the total revenue and order count for 2018?

SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(op.payment_value)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(op.payment_value)::NUMERIC, 2) AS avg_order_value
FROM orders o
JOIN order_payments op ON o.order_id = op.order_id
WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
    AND o.order_status = 'delivered';

-- Alternative with more detail:
SELECT
    EXTRACT(YEAR FROM o.order_purchase_timestamp) AS year,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_product_revenue,
    ROUND(SUM(oi.freight_value)::NUMERIC, 2) AS total_freight_revenue,
    ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price + oi.freight_value)::NUMERIC, 2) AS avg_item_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
    AND o.order_status = 'delivered'
GROUP BY EXTRACT(YEAR FROM o.order_purchase_timestamp);

-- ================================================================

-- 2. What is the total_sales, average_order_sales, and first_order_date by customer?
-- Round the values to 2 decimal places & order by total_sales descending
-- limit to 1000 results

SELECT
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS order_count,
    MIN(o.order_purchase_timestamp) AS first_order_date,
    MAX(o.order_purchase_timestamp) AS last_order_date,
    ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_sales,
    ROUND(AVG(oi.price + oi.freight_value)::NUMERIC, 2) AS average_order_sales
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id, c.customer_city, c.customer_state
ORDER BY total_sales DESC
LIMIT 1000;

-- ================================================================

-- 3. Who are the top 10 most successful sellers?

-- By total revenue
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS total_items_sold,
    COUNT(DISTINCT oi.product_id) AS unique_products,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price)::NUMERIC, 2) AS avg_item_price,
    ROUND(AVG(r.review_score)::NUMERIC, 2) AS avg_review_score
FROM sellers s
JOIN order_items oi ON s.seller_id = oi.seller_id
JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY total_revenue DESC
LIMIT 10;

-- Alternative: By number of orders
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS total_items_sold,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price)::NUMERIC, 2) AS avg_item_price
FROM sellers s
JOIN order_items oi ON s.seller_id = oi.seller_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY total_orders DESC
LIMIT 10;

-- ================================================================

-- 4. What's the preferred payment method by product category?

WITH category_payment_counts AS (
    SELECT
        p.product_category_name,
        pct.product_category_name_english,
        op.payment_type,
        COUNT(*) AS payment_count,
        ROUND(SUM(op.payment_value)::NUMERIC, 2) AS total_value
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_translation pct
        ON p.product_category_name = pct.product_category_name
    JOIN order_payments op ON oi.order_id = op.order_id
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY p.product_category_name, pct.product_category_name_english, op.payment_type
),
ranked_payments AS (
    SELECT
        product_category_name,
        product_category_name_english,
        payment_type,
        payment_count,
        total_value,
        ROW_NUMBER() OVER (PARTITION BY product_category_name ORDER BY payment_count DESC) AS rank
    FROM category_payment_counts
)
SELECT
    product_category_name,
    product_category_name_english,
    payment_type AS preferred_payment_method,
    payment_count,
    total_value
FROM ranked_payments
WHERE rank = 1
ORDER BY payment_count DESC;

-- Alternative: Show all payment methods per category with percentages
SELECT
    p.product_category_name,
    pct.product_category_name_english,
    op.payment_type,
    COUNT(*) AS payment_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY p.product_category_name), 2) AS percentage,
    ROUND(SUM(op.payment_value)::NUMERIC, 2) AS total_value
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct
    ON p.product_category_name = pct.product_category_name
JOIN order_payments op ON oi.order_id = op.order_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name, pct.product_category_name_english, op.payment_type
ORDER BY p.product_category_name, payment_count DESC;

-- ================================================================
-- BONUS AGGREGATE QUERIES
-- ================================================================

-- Top 5 cities by revenue
SELECT
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price + oi.freight_value)::NUMERIC, 2) AS avg_order_value
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_city, c.customer_state
ORDER BY total_revenue DESC
LIMIT 5;

-- Monthly revenue trend for 2017-2018
SELECT
    TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price)::NUMERIC, 2) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2019-01-01'
GROUP BY TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM')
ORDER BY month;

-- Product category performance
SELECT
    p.product_category_name,
    pct.product_category_name_english,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS total_items_sold,
    COUNT(DISTINCT oi.product_id) AS unique_products,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price)::NUMERIC, 2) AS avg_item_price,
    ROUND(AVG(r.review_score)::NUMERIC, 2) AS avg_review_score
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct
    ON p.product_category_name = pct.product_category_name
JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name, pct.product_category_name_english
ORDER BY total_revenue DESC
LIMIT 20;
