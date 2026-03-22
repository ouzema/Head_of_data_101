-- ================================================================
-- ADVANCED SQL QUERIES - PostgreSQL Version
-- ================================================================
-- Answer all the questions below with advanced SQL queries
-- Using: PARTITION BY, CASE WHEN, Window Functions, CTEs
-- ================================================================

-- 1. Where are located the clients that ordered more than the average?

WITH customer_spending AS (
    SELECT
        c.customer_unique_id,
        c.customer_city,
        c.customer_state,
        c.customer_zip_code_prefix,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_spent
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id, c.customer_city, c.customer_state, c.customer_zip_code_prefix
),
avg_spending AS (
    SELECT ROUND(AVG(total_spent)::NUMERIC, 2) AS average_spent
    FROM customer_spending
)
SELECT
    cs.customer_unique_id,
    cs.customer_city,
    cs.customer_state,
    cs.customer_zip_code_prefix,
    cs.total_orders,
    cs.total_spent,
    av.average_spent,
    ROUND((cs.total_spent - av.average_spent)::NUMERIC, 2) AS above_average_by
FROM customer_spending cs
CROSS JOIN avg_spending av
WHERE cs.total_spent > av.average_spent
ORDER BY cs.total_spent DESC;

-- Geographic distribution of high spenders
WITH customer_spending AS (
    SELECT
        c.customer_unique_id,
        c.customer_city,
        c.customer_state,
        ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_spent
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id, c.customer_city, c.customer_state
),
avg_spending AS (
    SELECT AVG(total_spent) AS average_spent
    FROM customer_spending
)
SELECT
    cs.customer_state,
    cs.customer_city,
    COUNT(*) AS high_spending_customers,
    ROUND(AVG(cs.total_spent)::NUMERIC, 2) AS avg_spending_in_city,
    ROUND(MAX(cs.total_spent)::NUMERIC, 2) AS max_spending_in_city
FROM customer_spending cs
CROSS JOIN avg_spending av
WHERE cs.total_spent > av.average_spent
GROUP BY cs.customer_state, cs.customer_city
ORDER BY high_spending_customers DESC, avg_spending_in_city DESC
LIMIT 20;

-- ================================================================

-- 2. Segment clients in categories based on the amount spent (use CASE WHEN)

WITH customer_spending AS (
    SELECT
        c.customer_unique_id,
        c.customer_city,
        c.customer_state,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_spent,
        ROUND(AVG(oi.price + oi.freight_value)::NUMERIC, 2) AS avg_order_value,
        MIN(o.order_purchase_timestamp) AS first_order_date,
        MAX(o.order_purchase_timestamp) AS last_order_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id, c.customer_city, c.customer_state
)
SELECT
    customer_unique_id,
    customer_city,
    customer_state,
    total_orders,
    total_spent,
    avg_order_value,
    first_order_date,
    last_order_date,
    -- Spending segment based on total spent
    CASE
        WHEN total_spent >= 5000 THEN 'VIP'
        WHEN total_spent >= 2000 THEN 'High Value'
        WHEN total_spent >= 1000 THEN 'Medium Value'
        WHEN total_spent >= 500 THEN 'Regular'
        ELSE 'Low Value'
    END AS spending_segment,
    -- Order frequency segment
    CASE
        WHEN total_orders >= 5 THEN 'Frequent Buyer'
        WHEN total_orders >= 3 THEN 'Repeat Customer'
        WHEN total_orders = 2 THEN 'Second Purchase'
        ELSE 'One-Time Customer'
    END AS frequency_segment,
    -- Average order value segment
    CASE
        WHEN avg_order_value >= 1000 THEN 'Premium Orders'
        WHEN avg_order_value >= 500 THEN 'High Value Orders'
        WHEN avg_order_value >= 200 THEN 'Medium Value Orders'
        ELSE 'Low Value Orders'
    END AS order_value_segment,
    -- Recency segment (days since last order, assuming current date is 2018-09-04)
    CASE
        WHEN last_order_date >= '2018-09-04'::DATE - INTERVAL '30 days' THEN 'Active (Last 30 days)'
        WHEN last_order_date >= '2018-09-04'::DATE - INTERVAL '90 days' THEN 'Recent (Last 90 days)'
        WHEN last_order_date >= '2018-09-04'::DATE - INTERVAL '180 days' THEN 'Inactive (3-6 months)'
        ELSE 'Churned (6+ months)'
    END AS recency_segment
FROM customer_spending
ORDER BY total_spent DESC;

-- Summary by segment
WITH customer_spending AS (
    SELECT
        c.customer_unique_id,
        ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_spent
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
segmented AS (
    SELECT
        customer_unique_id,
        total_spent,
        CASE
            WHEN total_spent >= 5000 THEN 'VIP'
            WHEN total_spent >= 2000 THEN 'High Value'
            WHEN total_spent >= 1000 THEN 'Medium Value'
            WHEN total_spent >= 500 THEN 'Regular'
            ELSE 'Low Value'
        END AS spending_segment
    FROM customer_spending
)
SELECT
    spending_segment,
    COUNT(*) AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage_of_customers,
    ROUND(SUM(total_spent)::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(total_spent) * 100.0 / SUM(SUM(total_spent)) OVER (), 2) AS percentage_of_revenue,
    ROUND(AVG(total_spent)::NUMERIC, 2) AS avg_spending,
    ROUND(MIN(total_spent)::NUMERIC, 2) AS min_spending,
    ROUND(MAX(total_spent)::NUMERIC, 2) AS max_spending
FROM segmented
GROUP BY spending_segment
ORDER BY
    CASE spending_segment
        WHEN 'VIP' THEN 1
        WHEN 'High Value' THEN 2
        WHEN 'Medium Value' THEN 3
        WHEN 'Regular' THEN 4
        ELSE 5
    END;

-- ================================================================

-- 3. Compute the difference in days between the first and last order of a client.
--    Compute then the average (use PARTITION BY)

WITH customer_order_dates AS (
    SELECT
        c.customer_unique_id,
        c.customer_city,
        c.customer_state,
        o.order_id,
        o.order_purchase_timestamp,
        COUNT(*) OVER (PARTITION BY c.customer_unique_id) AS total_orders,
        MIN(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id) AS first_order_date,
        MAX(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id) AS last_order_date,
        EXTRACT(DAY FROM
            MAX(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id) -
            MIN(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id)
        ) AS days_between_first_last
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
customer_summary AS (
    SELECT DISTINCT
        customer_unique_id,
        customer_city,
        customer_state,
        total_orders,
        first_order_date,
        last_order_date,
        days_between_first_last
    FROM customer_order_dates
    WHERE total_orders > 1  -- Only customers with multiple orders
)
SELECT
    customer_unique_id,
    customer_city,
    customer_state,
    total_orders,
    first_order_date,
    last_order_date,
    days_between_first_last,
    ROUND(days_between_first_last::NUMERIC / NULLIF(total_orders - 1, 0), 2) AS avg_days_between_orders
FROM customer_summary
ORDER BY days_between_first_last DESC;

-- Overall average for all customers with multiple orders
WITH customer_order_dates AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        MIN(o.order_purchase_timestamp) AS first_order_date,
        MAX(o.order_purchase_timestamp) AS last_order_date,
        EXTRACT(DAY FROM
            MAX(o.order_purchase_timestamp) - MIN(o.order_purchase_timestamp)
        ) AS days_between_first_last
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
    HAVING COUNT(DISTINCT o.order_id) > 1
)
SELECT
    COUNT(*) AS customers_with_multiple_orders,
    ROUND(AVG(days_between_first_last)::NUMERIC, 2) AS avg_days_between_first_last_order,
    ROUND(AVG(days_between_first_last::NUMERIC / NULLIF(total_orders - 1, 0)), 2) AS avg_days_between_consecutive_orders,
    ROUND(MIN(days_between_first_last)::NUMERIC, 2) AS min_days,
    ROUND(MAX(days_between_first_last)::NUMERIC, 2) AS max_days,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_between_first_last)::NUMERIC, 2) AS median_days
FROM customer_order_dates;

-- ================================================================

-- 4. Add a column to the query in basics question 2:
--    what was their first product category purchased?

WITH customer_first_purchase AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,
        p.product_category_name,
        pct.product_category_name_english,
        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp, oi.order_item_id
        ) AS purchase_rank
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_translation pct
        ON p.product_category_name = pct.product_category_name
    WHERE o.order_status = 'delivered'
),
first_category AS (
    SELECT
        customer_unique_id,
        product_category_name AS first_category,
        product_category_name_english AS first_category_english
    FROM customer_first_purchase
    WHERE purchase_rank = 1
)
SELECT
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS order_count,
    MIN(o.order_purchase_timestamp) AS first_order_date,
    MAX(o.order_purchase_timestamp) AS last_order_date,
    ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS total_sales,
    ROUND(AVG(oi.price + oi.freight_value)::NUMERIC, 2) AS average_order_sales,
    fc.first_category AS first_product_category,
    fc.first_category_english AS first_product_category_english
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN first_category fc ON c.customer_unique_id = fc.customer_unique_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id, c.customer_city, c.customer_state,
         fc.first_category, fc.first_category_english
ORDER BY total_sales DESC
LIMIT 1000;

-- ================================================================
-- BONUS ADVANCED QUERIES
-- ================================================================

-- Customer cohort analysis by first purchase month
WITH customer_cohorts AS (
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month,
        MIN(o.order_purchase_timestamp) AS first_purchase_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
cohort_orders AS (
    SELECT
        cc.cohort_month,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month,
        EXTRACT(MONTH FROM AGE(o.order_purchase_timestamp, cc.first_purchase_date)) AS months_since_first_purchase,
        COUNT(DISTINCT o.order_id) AS orders,
        COUNT(DISTINCT c.customer_unique_id) AS active_customers,
        ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS revenue
    FROM customer_cohorts cc
    JOIN customers c ON cc.customer_unique_id = c.customer_unique_id
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY cc.cohort_month, DATE_TRUNC('month', o.order_purchase_timestamp),
             EXTRACT(MONTH FROM AGE(o.order_purchase_timestamp, cc.first_purchase_date))
)
SELECT
    TO_CHAR(cohort_month, 'YYYY-MM') AS cohort,
    months_since_first_purchase,
    active_customers,
    orders,
    revenue,
    ROUND(revenue / NULLIF(active_customers, 0), 2) AS revenue_per_customer
FROM cohort_orders
WHERE months_since_first_purchase <= 12
ORDER BY cohort_month, months_since_first_purchase;

-- Product category switching analysis
WITH customer_categories AS (
    SELECT
        c.customer_unique_id,
        o.order_purchase_timestamp,
        p.product_category_name,
        pct.product_category_name_english,
        LAG(p.product_category_name) OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp
        ) AS previous_category,
        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp
        ) AS purchase_number
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_translation pct
        ON p.product_category_name = pct.product_category_name
    WHERE o.order_status = 'delivered'
)
SELECT
    previous_category,
    product_category_name AS next_category,
    COUNT(*) AS transition_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY previous_category), 2) AS percentage
FROM customer_categories
WHERE previous_category IS NOT NULL
    AND purchase_number > 1
GROUP BY previous_category, product_category_name
HAVING COUNT(*) >= 10
ORDER BY previous_category, transition_count DESC;
