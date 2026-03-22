-- ================================================================
-- ORDER SUMMARY TABLE - PostgreSQL Version
-- ================================================================
-- Comprehensive order fact table with 32+ columns
-- covering order details, delivery, payments, reviews, and analytics
-- ================================================================

CREATE TABLE IF NOT EXISTS order_summary AS

WITH order_base AS (
    -- Base order information
    SELECT
        o.order_id,
        c.customer_unique_id,
        c.customer_zip_code_prefix,
        c.customer_city,
        c.customer_state,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
),

order_items_agg AS (
    -- Aggregate order items metrics
    SELECT
        oi.order_id,
        COUNT(*) AS total_items,
        COUNT(DISTINCT oi.product_id) AS unique_products,
        COUNT(DISTINCT oi.seller_id) AS unique_sellers,
        SUM(oi.price) AS total_order_value,
        SUM(oi.freight_value) AS total_freight_value,
        AVG(oi.price) AS avg_item_price,
        STRING_AGG(DISTINCT oi.seller_id, ', ') AS seller_ids_string,
        ARRAY_AGG(DISTINCT p.product_category_name) AS product_categories
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    GROUP BY oi.order_id
),

payment_agg AS (
    -- Payment metrics aggregation
    SELECT
        op.order_id,
        MAX(op.payment_installments) AS payment_installments_count,
        ARRAY_AGG(DISTINCT op.payment_type) AS payment_types,
        SUM(op.payment_value) AS total_payment_amount,
        SUM(CASE WHEN op.payment_type = 'credit_card' THEN op.payment_value ELSE 0 END) AS credit_card_amount,
        SUM(CASE WHEN op.payment_type = 'voucher' THEN op.payment_value ELSE 0 END) AS voucher_amount,
        SUM(CASE WHEN op.payment_type = 'boleto' THEN op.payment_value ELSE 0 END) AS boleto_amount,
        SUM(CASE WHEN op.payment_type = 'debit_card' THEN op.payment_value ELSE 0 END) AS debit_card_amount
    FROM order_payments op
    GROUP BY op.order_id
),

review_agg AS (
    -- Review metrics aggregation
    SELECT
        r.order_id,
        COUNT(r.review_id) AS total_reviews,
        AVG(r.review_score) AS avg_review_score,
        MIN(r.review_score) AS min_review_score,
        MAX(r.review_score) AS max_review_score,
        ARRAY_AGG(r.review_comment_title) FILTER (WHERE r.review_comment_title IS NOT NULL) AS review_titles,
        STRING_AGG(r.review_comment_message, ' | ') FILTER (WHERE r.review_comment_message IS NOT NULL) AS review_messages,
        MIN(EXTRACT(DAY FROM r.review_creation_date - (SELECT order_purchase_timestamp FROM orders WHERE order_id = r.order_id))) AS days_to_review
    FROM order_reviews r
    GROUP BY r.order_id
),

customer_order_history AS (
    -- Customer order sequence and history
    SELECT
        o.order_id,
        c.customer_unique_id,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS order_sequence_number,
        COUNT(*) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS previous_order_count,
        AVG(oi.price + oi.freight_value) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS customer_avg_order_value
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
),

seller_location_match AS (
    -- Check if customer and seller are in same state
    SELECT
        oi.order_id,
        BOOL_OR(s.seller_state = c.customer_state) AS customer_seller_location_match
    FROM order_items oi
    JOIN sellers s ON oi.seller_id = s.seller_id
    JOIN orders o ON oi.order_id = o.order_id
    JOIN customers c ON o.customer_id = c.customer_id
    GROUP BY oi.order_id
),

state_metrics AS (
    -- State-level comparative metrics
    SELECT
        o.order_id,
        c.customer_state,
        oi.total_order_value,
        PERCENT_RANK() OVER (PARTITION BY c.customer_state ORDER BY oi.total_order_value) AS state_order_value_percentile
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_items_agg oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
),

delivery_speed_comparison AS (
    -- Compare delivery speed to state average
    WITH state_avg_delivery AS (
        SELECT
            c.customer_state,
            AVG(EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_purchase_timestamp)) AS avg_delivery_days
        FROM orders o
        JOIN customers c ON o.customer_id = c.customer_id
        WHERE o.order_status = 'delivered'
            AND o.order_delivered_customer_date IS NOT NULL
        GROUP BY c.customer_state
    )
    SELECT
        o.order_id,
        EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_purchase_timestamp) AS order_delivery_days,
        sad.avg_delivery_days AS state_avg_delivery_days,
        CASE
            WHEN EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_purchase_timestamp) < sad.avg_delivery_days THEN 'Faster than average'
            WHEN EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_purchase_timestamp) > sad.avg_delivery_days THEN 'Slower than average'
            ELSE 'Average'
        END AS delivery_speed_vs_state_avg
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    LEFT JOIN state_avg_delivery sad ON c.customer_state = sad.customer_state
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
)

-- Final SELECT combining all metrics
SELECT
    -- Order identifiers
    ob.order_id,
    ob.customer_unique_id,
    ob.order_status,
    ob.order_purchase_timestamp,
    ob.order_approved_at,
    ob.order_delivered_carrier_date,
    ob.order_delivered_customer_date,
    ob.order_estimated_delivery_date,

    -- Delivery metrics
    ROUND(EXTRACT(DAY FROM ob.order_delivered_customer_date - ob.order_purchase_timestamp)::NUMERIC, 2) AS actual_delivery_time_days,
    ROUND(EXTRACT(DAY FROM ob.order_delivered_customer_date - ob.order_estimated_delivery_date)::NUMERIC, 2) AS delivery_delay_days,
    CASE
        WHEN ob.order_delivered_customer_date <= ob.order_estimated_delivery_date THEN TRUE
        ELSE FALSE
    END AS is_delivered_on_time,

    -- Order items metrics
    COALESCE(oia.total_items, 0) AS total_items,
    COALESCE(oia.unique_products, 0) AS unique_products,
    COALESCE(oia.unique_sellers, 0) AS unique_sellers,
    ROUND(COALESCE(oia.total_order_value, 0)::NUMERIC, 2) AS total_order_value,
    ROUND(COALESCE(oia.total_freight_value, 0)::NUMERIC, 2) AS total_freight_value,
    ROUND(COALESCE(oia.avg_item_price, 0)::NUMERIC, 2) AS avg_item_price,
    COALESCE(oia.seller_ids_string, 'N/A') AS seller_ids_string,
    COALESCE(oia.product_categories, ARRAY[]::VARCHAR[]) AS product_categories,

    -- Payment metrics
    COALESCE(pa.payment_installments_count, 0) AS payment_installments_count,
    COALESCE(pa.payment_types, ARRAY[]::VARCHAR[]) AS payment_types,
    ROUND(COALESCE(pa.total_payment_amount, 0)::NUMERIC, 2) AS total_payment_amount,
    ROUND(COALESCE(pa.credit_card_amount, 0)::NUMERIC, 2) AS credit_card_amount,
    ROUND(COALESCE(pa.voucher_amount, 0)::NUMERIC, 2) AS voucher_amount,
    ROUND(COALESCE(pa.boleto_amount, 0)::NUMERIC, 2) AS boleto_amount,
    ROUND(COALESCE(pa.debit_card_amount, 0)::NUMERIC, 2) AS debit_card_amount,

    -- Review metrics
    COALESCE(ra.total_reviews, 0) AS total_reviews,
    ROUND(COALESCE(ra.avg_review_score, 0)::NUMERIC, 2) AS avg_review_score,
    COALESCE(ra.min_review_score, 0) AS min_review_score,
    COALESCE(ra.max_review_score, 0) AS max_review_score,
    COALESCE(ra.review_titles, ARRAY[]::TEXT[]) AS review_titles,
    COALESCE(ra.review_messages, '') AS review_messages,
    COALESCE(ra.days_to_review, 0) AS days_to_review,
    CASE
        WHEN COALESCE(ra.avg_review_score, 0) >= 4 THEN 'Satisfied'
        WHEN COALESCE(ra.avg_review_score, 0) >= 3 THEN 'Neutral'
        WHEN COALESCE(ra.avg_review_score, 0) > 0 THEN 'Dissatisfied'
        ELSE 'No Review'
    END AS customer_satisfaction_category,

    -- Customer location metrics
    ob.customer_zip_code_prefix,
    ob.customer_city,
    ob.customer_state,
    COALESCE(slm.customer_seller_location_match, FALSE) AS customer_seller_location_match,

    -- Customer order history
    CASE WHEN coh.previous_order_count > 0 THEN TRUE ELSE FALSE END AS is_repeat_order,
    COALESCE(coh.order_sequence_number, 1) AS order_sequence_number,
    FALSE AS is_repeat_seller_purchase, -- Simplified - full implementation would require more complex logic
    ROUND((COALESCE(oia.total_order_value, 0) - COALESCE(coh.customer_avg_order_value, 0))::NUMERIC, 2) AS order_value_vs_customer_avg,

    -- State comparative metrics
    ROUND(COALESCE(sm.state_order_value_percentile * 100, 0)::NUMERIC, 2) AS state_order_value_percentile,
    COALESCE(dsc.delivery_speed_vs_state_avg, 'N/A') AS delivery_speed_vs_state_avg,

    -- Business categorization
    CASE
        WHEN COALESCE(oia.total_order_value, 0) >= 1000 THEN 'High Value'
        WHEN COALESCE(oia.total_order_value, 0) >= 500 THEN 'Medium Value'
        WHEN COALESCE(oia.total_order_value, 0) >= 100 THEN 'Regular Value'
        ELSE 'Low Value'
    END AS order_value_category,
    ROUND((COALESCE(oia.total_order_value, 0) - COALESCE(oia.total_freight_value, 0))::NUMERIC, 2) AS gross_profit,
    CASE
        WHEN EXTRACT(MONTH FROM ob.order_purchase_timestamp) = 12 THEN 'Christmas'
        WHEN EXTRACT(MONTH FROM ob.order_purchase_timestamp) = 11 AND EXTRACT(DAY FROM ob.order_purchase_timestamp) >= 20 THEN 'Black Friday'
        WHEN EXTRACT(MONTH FROM ob.order_purchase_timestamp) = 4 THEN 'Easter'
        WHEN EXTRACT(MONTH FROM ob.order_purchase_timestamp) IN (6, 7) THEN 'Mid-Year Sale'
        ELSE 'Regular'
    END AS shopping_season_category,

    -- Time metrics
    CURRENT_TIMESTAMP AS etl_timestamp

FROM order_base ob
LEFT JOIN order_items_agg oia ON ob.order_id = oia.order_id
LEFT JOIN payment_agg pa ON ob.order_id = pa.order_id
LEFT JOIN review_agg ra ON ob.order_id = ra.order_id
LEFT JOIN customer_order_history coh ON ob.order_id = coh.order_id
LEFT JOIN seller_location_match slm ON ob.order_id = slm.order_id
LEFT JOIN state_metrics sm ON ob.order_id = sm.order_id
LEFT JOIN delivery_speed_comparison dsc ON ob.order_id = dsc.order_id;

-- ================================================================
-- CREATE INDEXES FOR PERFORMANCE
-- ================================================================

CREATE INDEX idx_order_summary_order_id ON order_summary(order_id);
CREATE INDEX idx_order_summary_customer_id ON order_summary(customer_unique_id);
CREATE INDEX idx_order_summary_status ON order_summary(order_status);
CREATE INDEX idx_order_summary_purchase_date ON order_summary(order_purchase_timestamp);
CREATE INDEX idx_order_summary_state ON order_summary(customer_state);
CREATE INDEX idx_order_summary_value_category ON order_summary(order_value_category);
CREATE INDEX idx_order_summary_season ON order_summary(shopping_season_category);

-- ================================================================
-- VERIFICATION QUERIES
-- ================================================================

-- Count total orders
SELECT COUNT(*) AS total_orders FROM order_summary;

-- Order status distribution
SELECT
    order_status,
    COUNT(*) AS order_count,
    ROUND(AVG(total_order_value), 2) AS avg_order_value
FROM order_summary
GROUP BY order_status
ORDER BY order_count DESC;

-- Top orders by value
SELECT
    order_id,
    customer_unique_id,
    customer_state,
    total_order_value,
    total_items,
    order_value_category,
    customer_satisfaction_category
FROM order_summary
WHERE order_status = 'delivered'
ORDER BY total_order_value DESC
LIMIT 10;

-- Shopping season performance
SELECT
    shopping_season_category,
    COUNT(*) AS order_count,
    ROUND(AVG(total_order_value), 2) AS avg_order_value,
    ROUND(SUM(total_order_value), 2) AS total_revenue
FROM order_summary
WHERE order_status = 'delivered'
GROUP BY shopping_season_category
ORDER BY total_revenue DESC;
