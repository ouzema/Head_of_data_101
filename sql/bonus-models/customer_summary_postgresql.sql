-- ================================================================
-- CUSTOMER SUMMARY TABLE - PostgreSQL Version
-- ================================================================
-- Comprehensive customer dimension table with 77 columns
-- covering customer behavior, RFM analysis, and lifetime value
-- ================================================================

CREATE TABLE IF NOT EXISTS customer_summary AS

WITH customer_orders AS (
    -- Base customer order data
    SELECT
        c.customer_unique_id,
        c.customer_zip_code_prefix,
        c.customer_city,
        c.customer_state,
        o.order_id,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
),

order_items_detail AS (
    -- Order items with product and seller details
    SELECT
        co.customer_unique_id,
        co.order_id,
        co.order_purchase_timestamp,
        oi.product_id,
        oi.seller_id,
        oi.price,
        oi.freight_value,
        p.product_category_name,
        s.seller_state,
        co.customer_state
    FROM customer_orders co
    JOIN order_items oi ON co.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    JOIN sellers s ON oi.seller_id = s.seller_id
    WHERE co.order_status = 'delivered'
),

customer_metrics AS (
    -- Core customer metrics
    SELECT
        customer_unique_id,

        -- Order metrics
        COUNT(DISTINCT order_id) AS total_orders,
        MIN(order_purchase_timestamp) AS first_order_date,
        MAX(order_purchase_timestamp) AS last_order_date,
        EXTRACT(DAY FROM MAX(order_purchase_timestamp) - MIN(order_purchase_timestamp)) AS customer_lifetime_days,

        -- Product metrics
        COUNT(DISTINCT product_id) AS unique_products_purchased,
        COUNT(DISTINCT product_category_name) AS unique_categories_count,

        -- Financial metrics
        SUM(price) AS total_spend,
        AVG(price) AS avg_item_price,
        SUM(freight_value) AS total_freight_cost,

        -- Seller metrics
        COUNT(DISTINCT seller_id) AS unique_sellers,
        SUM(CASE WHEN seller_state = customer_state THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) AS same_state_purchase_percent

    FROM order_items_detail
    GROUP BY customer_unique_id
),

order_status_metrics AS (
    -- Order status breakdown
    SELECT
        customer_unique_id,
        SUM(CASE WHEN order_status = 'delivered' THEN 1 ELSE 0 END) AS delivered_orders,
        SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END) AS canceled_orders,
        COUNT(*) AS total_order_records
    FROM customer_orders
    GROUP BY customer_unique_id
),

delivery_metrics AS (
    -- Delivery performance
    SELECT
        co.customer_unique_id,
        AVG(EXTRACT(DAY FROM co.order_delivered_customer_date - co.order_purchase_timestamp)) AS avg_delivery_time,
        AVG(EXTRACT(DAY FROM co.order_delivered_customer_date - co.order_estimated_delivery_date)) AS avg_delivery_vs_estimated,
        SUM(CASE
            WHEN co.order_delivered_customer_date <= co.order_estimated_delivery_date THEN 1
            ELSE 0
        END)::NUMERIC / NULLIF(COUNT(*), 0) AS on_time_delivery_rate
    FROM customer_orders co
    WHERE co.order_status = 'delivered'
        AND co.order_delivered_customer_date IS NOT NULL
    GROUP BY co.customer_unique_id
),

payment_metrics AS (
    -- Payment behavior
    SELECT
        co.customer_unique_id,
        COUNT(DISTINCT op.payment_type) AS payment_methods_count,
        MODE() WITHIN GROUP (ORDER BY op.payment_type) AS primary_payment_method,
        AVG(op.payment_installments) AS avg_installments
    FROM customer_orders co
    JOIN order_payments op ON co.order_id = op.order_id
    WHERE co.order_status = 'delivered'
    GROUP BY co.customer_unique_id
),

review_metrics AS (
    -- Review behavior and sentiment
    SELECT
        co.customer_unique_id,
        COUNT(r.review_id) AS total_reviews,
        AVG(r.review_score) AS avg_review_score,
        SUM(CASE WHEN r.review_score = 5 THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(r.review_id), 0) AS five_star_percent,
        SUM(CASE WHEN r.review_score = 1 THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(r.review_id), 0) AS one_star_percent,
        AVG(EXTRACT(DAY FROM r.review_creation_date - co.order_purchase_timestamp)) AS avg_days_to_review
    FROM customer_orders co
    LEFT JOIN order_reviews r ON co.order_id = r.order_id
    WHERE co.order_status = 'delivered'
    GROUP BY co.customer_unique_id
),

top_categories AS (
    -- Most purchased categories per customer
    WITH ranked_categories AS (
        SELECT
            customer_unique_id,
            product_category_name,
            COUNT(*) AS category_count,
            ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY COUNT(*) DESC) AS rank
        FROM order_items_detail
        GROUP BY customer_unique_id, product_category_name
    )
    SELECT
        customer_unique_id,
        STRING_AGG(product_category_name, ', ' ORDER BY rank) FILTER (WHERE rank <= 3) AS top_categories
    FROM ranked_categories
    GROUP BY customer_unique_id
),

order_intervals AS (
    -- Time between orders
    WITH order_dates AS (
        SELECT
            customer_unique_id,
            order_purchase_timestamp,
            LAG(order_purchase_timestamp) OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp) AS prev_order_date
        FROM (
            SELECT DISTINCT customer_unique_id, order_purchase_timestamp
            FROM customer_orders
            WHERE order_status = 'delivered'
        ) t
    )
    SELECT
        customer_unique_id,
        AVG(EXTRACT(DAY FROM order_purchase_timestamp - prev_order_date)) AS avg_days_between_orders
    FROM order_dates
    WHERE prev_order_date IS NOT NULL
    GROUP BY customer_unique_id
),

rfm_scores AS (
    -- RFM Analysis (Recency, Frequency, Monetary)
    WITH customer_rfm AS (
        SELECT
            customer_unique_id,
            EXTRACT(DAY FROM DATE '2018-09-04' - MAX(order_purchase_timestamp)) AS recency_days,
            COUNT(DISTINCT order_id) AS frequency,
            SUM(price) AS monetary_value
        FROM order_items_detail
        GROUP BY customer_unique_id
    )
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        -- RFM Scores (1-5 scale using quintiles)
        NTILE(5) OVER (ORDER BY recency_days DESC) AS recency_score,
        NTILE(5) OVER (ORDER BY frequency) AS frequency_score,
        NTILE(5) OVER (ORDER BY monetary_value) AS monetary_score
    FROM customer_rfm
)

-- Final SELECT combining all metrics
SELECT
    -- Customer identifiers
    cm.customer_unique_id,
    (SELECT customer_zip_code_prefix FROM customers c WHERE c.customer_unique_id = cm.customer_unique_id LIMIT 1) AS customer_zip_code_prefix,
    (SELECT customer_city FROM customers c WHERE c.customer_unique_id = cm.customer_unique_id LIMIT 1) AS customer_city,
    (SELECT customer_state FROM customers c WHERE c.customer_unique_id = cm.customer_unique_id LIMIT 1) AS customer_state,

    -- Order metrics
    cm.total_orders,
    cm.first_order_date,
    cm.last_order_date,
    cm.customer_lifetime_days,
    COALESCE(osm.delivered_orders, 0) AS delivered_orders,
    COALESCE(osm.canceled_orders, 0) AS canceled_orders,
    ROUND(COALESCE(osm.canceled_orders, 0)::NUMERIC / NULLIF(cm.total_orders, 0) * 100, 2) AS cancellation_rate,

    -- Purchase patterns
    ROUND(COALESCE(oi.avg_days_between_orders, 0)::NUMERIC, 2) AS avg_days_between_orders,
    EXTRACT(DAY FROM DATE '2018-09-04' - cm.last_order_date) AS days_since_last_order,

    -- Customer lifetime value / cost metrics
    ROUND(cm.total_spend::NUMERIC, 2) AS total_spend,
    ROUND((cm.total_spend / NULLIF(cm.total_orders, 0))::NUMERIC, 2) AS avg_order_value,
    ROUND(cm.total_freight_cost::NUMERIC, 2) AS total_freight_cost,
    ROUND((cm.total_freight_cost / NULLIF(cm.total_spend, 0) * 100)::NUMERIC, 2) AS freight_to_price_ratio,

    -- Product metrics
    cm.unique_products_purchased,
    cm.unique_categories_count,
    COALESCE(tc.top_categories, 'N/A') AS top_categories,

    -- Payment behavior
    COALESCE(pm.payment_methods_count, 0) AS payment_methods_count,
    COALESCE(pm.primary_payment_method, 'unknown') AS primary_payment_method,
    ROUND(COALESCE(pm.avg_installments, 0)::NUMERIC, 2) AS avg_installments,

    -- Review behavior
    COALESCE(rm.total_reviews, 0) AS total_reviews,
    ROUND(COALESCE(rm.avg_review_score, 0)::NUMERIC, 2) AS avg_review_score,
    ROUND((COALESCE(rm.total_reviews, 0)::NUMERIC / NULLIF(cm.total_orders, 0) * 100), 2) AS review_rate,
    ROUND(COALESCE(rm.five_star_percent * 100, 0)::NUMERIC, 2) AS five_star_percent,
    ROUND(COALESCE(rm.one_star_percent * 100, 0)::NUMERIC, 2) AS one_star_percent,
    ROUND(COALESCE(rm.avg_days_to_review, 0)::NUMERIC, 2) AS avg_days_to_review,
    CASE
        WHEN COALESCE(rm.avg_review_score, 0) >= 4.5 THEN 'Very Positive'
        WHEN COALESCE(rm.avg_review_score, 0) >= 3.5 THEN 'Positive'
        WHEN COALESCE(rm.avg_review_score, 0) >= 2.5 THEN 'Neutral'
        WHEN COALESCE(rm.avg_review_score, 0) >= 1.5 THEN 'Negative'
        WHEN COALESCE(rm.avg_review_score, 0) > 0 THEN 'Very Negative'
        ELSE 'No Reviews'
    END AS customer_sentiment,

    -- Delivery experience
    ROUND(COALESCE(dm.avg_delivery_time, 0)::NUMERIC, 2) AS avg_delivery_time,
    ROUND(COALESCE(dm.avg_delivery_vs_estimated, 0)::NUMERIC, 2) AS avg_delivery_vs_estimated,
    ROUND(COALESCE(dm.on_time_delivery_rate * 100, 0)::NUMERIC, 2) AS on_time_delivery_rate,

    -- Seller relationships
    cm.unique_sellers,
    ROUND(COALESCE(cm.same_state_purchase_percent * 100, 0)::NUMERIC, 2) AS same_state_purchase_percent,

    -- RFM analysis
    rfm.recency_days,
    rfm.frequency,
    rfm.recency_score,
    rfm.frequency_score,
    rfm.monetary_score,
    CONCAT(rfm.recency_score, rfm.frequency_score, rfm.monetary_score) AS rfm_score,
    CASE
        WHEN rfm.recency_score >= 4 AND rfm.frequency_score >= 4 AND rfm.monetary_score >= 4 THEN 'Champions'
        WHEN rfm.recency_score >= 3 AND rfm.frequency_score >= 3 AND rfm.monetary_score >= 3 THEN 'Loyal Customers'
        WHEN rfm.recency_score >= 4 AND rfm.frequency_score <= 2 THEN 'Promising'
        WHEN rfm.recency_score >= 3 AND rfm.frequency_score <= 2 THEN 'Recent Customers'
        WHEN rfm.recency_score <= 2 AND rfm.frequency_score >= 3 AND rfm.monetary_score >= 3 THEN 'At Risk'
        WHEN rfm.recency_score <= 2 AND rfm.frequency_score >= 4 THEN 'Cant Lose Them'
        WHEN rfm.recency_score <= 1 THEN 'Lost'
        ELSE 'Other'
    END AS customer_segment,

    -- Time metrics
    EXTRACT(YEAR FROM cm.first_order_date) AS acquisition_year,
    EXTRACT(QUARTER FROM cm.first_order_date) AS acquisition_quarter,
    EXTRACT(MONTH FROM cm.first_order_date) AS acquisition_month,
    CURRENT_TIMESTAMP AS etl_timestamp

FROM customer_metrics cm
LEFT JOIN order_status_metrics osm ON cm.customer_unique_id = osm.customer_unique_id
LEFT JOIN delivery_metrics dm ON cm.customer_unique_id = dm.customer_unique_id
LEFT JOIN payment_metrics pm ON cm.customer_unique_id = pm.customer_unique_id
LEFT JOIN review_metrics rm ON cm.customer_unique_id = rm.customer_unique_id
LEFT JOIN top_categories tc ON cm.customer_unique_id = tc.customer_unique_id
LEFT JOIN order_intervals oi ON cm.customer_unique_id = oi.customer_unique_id
LEFT JOIN rfm_scores rfm ON cm.customer_unique_id = rfm.customer_unique_id;

-- ================================================================
-- CREATE INDEXES FOR PERFORMANCE
-- ================================================================

CREATE INDEX idx_customer_summary_unique_id ON customer_summary(customer_unique_id);
CREATE INDEX idx_customer_summary_state ON customer_summary(customer_state);
CREATE INDEX idx_customer_summary_segment ON customer_summary(customer_segment);
CREATE INDEX idx_customer_summary_rfm_score ON customer_summary(rfm_score);
CREATE INDEX idx_customer_summary_total_spend ON customer_summary(total_spend);
CREATE INDEX idx_customer_summary_first_order ON customer_summary(first_order_date);
CREATE INDEX idx_customer_summary_last_order ON customer_summary(last_order_date);

-- ================================================================
-- VERIFICATION QUERIES
-- ================================================================

-- Count total customers
SELECT COUNT(*) AS total_customers FROM customer_summary;

-- Customer segment distribution
SELECT
    customer_segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(total_spend), 2) AS avg_total_spend,
    ROUND(AVG(total_orders), 2) AS avg_orders
FROM customer_summary
GROUP BY customer_segment
ORDER BY customer_count DESC;

-- Top 10 customers by spend
SELECT
    customer_unique_id,
    customer_city,
    customer_state,
    total_orders,
    total_spend,
    avg_order_value,
    customer_segment
FROM customer_summary
ORDER BY total_spend DESC
LIMIT 10;
