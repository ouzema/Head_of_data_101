-- ================================================================
-- PRODUCT SUMMARY TABLE - PostgreSQL Version
-- ================================================================
-- Comprehensive product dimension table with 54+ columns
-- covering sales metrics, trends, reviews, and performance analytics
-- ================================================================

CREATE TABLE IF NOT EXISTS product_summary AS

WITH product_base AS (
    -- Base product information with physical attributes
    SELECT
        p.product_id,
        p.product_category_name,
        p.product_weight_g,
        p.product_length_cm,
        p.product_height_cm,
        p.product_width_cm,
        (COALESCE(p.product_length_cm, 0) * COALESCE(p.product_height_cm, 0) * COALESCE(p.product_width_cm, 0)) AS product_volume_cm3,
        p.product_photos_qty
    FROM products p
),

sales_metrics AS (
    -- Core sales metrics
    SELECT
        oi.product_id,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        COUNT(*) AS total_units_sold,
        MIN(o.order_purchase_timestamp) AS first_order_date,
        MAX(o.order_purchase_timestamp) AS last_order_date,
        EXTRACT(DAY FROM MAX(o.order_purchase_timestamp) - MIN(o.order_purchase_timestamp)) AS product_lifetime_days,
        SUM(oi.price) AS total_revenue,
        AVG(oi.price) AS avg_price,
        MIN(oi.price) AS min_price,
        MAX(oi.price) AS max_price,
        SUM(oi.freight_value) AS total_freight_value
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY oi.product_id
),

performance_metrics AS (
    -- Performance and velocity metrics
    SELECT
        product_id,
        total_units_sold,
        product_lifetime_days,
        total_revenue,
        CASE
            WHEN product_lifetime_days > 0 THEN ROUND((total_units_sold::NUMERIC / NULLIF(product_lifetime_days, 0)), 4)
            ELSE 0
        END AS sales_velocity,
        CASE
            WHEN product_lifetime_days > 0 THEN ROUND((total_revenue::NUMERIC / NULLIF(product_lifetime_days, 0)), 2)
            ELSE 0
        END AS daily_revenue,
        EXTRACT(DAY FROM DATE '2018-09-04' - last_order_date) AS days_since_last_order
    FROM sales_metrics
),

price_trends AS (
    -- Recent vs overall price trends
    WITH recent_prices AS (
        SELECT
            oi.product_id,
            AVG(oi.price) AS recent_avg_price
        FROM order_items oi
        JOIN orders o ON oi.order_id = o.order_id
        WHERE o.order_purchase_timestamp >= (SELECT MAX(order_purchase_timestamp) FROM orders) - INTERVAL '90 days'
            AND o.order_status = 'delivered'
        GROUP BY oi.product_id
    )
    SELECT
        sm.product_id,
        ROUND(((COALESCE(rp.recent_avg_price, sm.avg_price) - sm.avg_price) / NULLIF(sm.avg_price, 0) * 100)::NUMERIC, 2) AS recent_vs_overall_price_trend
    FROM sales_metrics sm
    LEFT JOIN recent_prices rp ON sm.product_id = rp.product_id
),

monthly_trends AS (
    -- Monthly sales patterns
    WITH monthly_sales AS (
        SELECT
            oi.product_id,
            DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
            COUNT(*) AS units_sold,
            SUM(oi.price) AS revenue
        FROM order_items oi
        JOIN orders o ON oi.order_id = o.order_id
        WHERE o.order_status = 'delivered'
        GROUP BY oi.product_id, DATE_TRUNC('month', o.order_purchase_timestamp)
    ),
    ranked_months AS (
        SELECT
            product_id,
            month,
            units_sold,
            ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY units_sold DESC) AS best_rank,
            ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY units_sold ASC) AS worst_rank
        FROM monthly_sales
    ),
    growth_rates AS (
        SELECT
            product_id,
            month,
            units_sold,
            LAG(units_sold) OVER (PARTITION BY product_id ORDER BY month) AS prev_month_sales,
            CASE
                WHEN LAG(units_sold) OVER (PARTITION BY product_id ORDER BY month) > 0
                THEN ((units_sold - LAG(units_sold) OVER (PARTITION BY product_id ORDER BY month))::NUMERIC / LAG(units_sold) OVER (PARTITION BY product_id ORDER BY month) * 100)
                ELSE NULL
            END AS growth_rate
        FROM monthly_sales
    )
    SELECT
        ms.product_id,
        TO_CHAR((SELECT month FROM ranked_months rm WHERE rm.product_id = ms.product_id AND rm.best_rank = 1 LIMIT 1), 'YYYY-MM') AS best_selling_month,
        TO_CHAR((SELECT month FROM ranked_months rm WHERE rm.product_id = ms.product_id AND rm.worst_rank = 1 LIMIT 1), 'YYYY-MM') AS worst_selling_month,
        ROUND(AVG(ms.units_sold)::NUMERIC, 2) AS avg_monthly_units,
        ROUND(STDDEV(ms.units_sold)::NUMERIC, 2) AS sales_volatility,
        ROUND(MAX(gr.growth_rate)::NUMERIC, 2) AS max_monthly_growth,
        ROUND(MIN(gr.growth_rate)::NUMERIC, 2) AS min_monthly_growth
    FROM monthly_sales ms
    LEFT JOIN growth_rates gr ON ms.product_id = gr.product_id AND ms.month = gr.month
    GROUP BY ms.product_id
),

category_performance AS (
    -- Product ranking within category
    WITH category_ranks AS (
        SELECT
            p.product_id,
            p.product_category_name,
            sm.total_units_sold,
            sm.total_revenue,
            ROW_NUMBER() OVER (PARTITION BY p.product_category_name ORDER BY sm.total_units_sold DESC) AS category_sales_rank,
            ROW_NUMBER() OVER (PARTITION BY p.product_category_name ORDER BY sm.total_revenue DESC) AS category_revenue_rank,
            PERCENT_RANK() OVER (PARTITION BY p.product_category_name ORDER BY sm.total_units_sold) AS category_sales_percentile,
            PERCENT_RANK() OVER (PARTITION BY p.product_category_name ORDER BY sm.total_revenue) AS category_revenue_percentile,
            COUNT(*) OVER (PARTITION BY p.product_category_name) AS category_size
        FROM products p
        JOIN sales_metrics sm ON p.product_id = sm.product_id
    )
    SELECT
        product_id,
        category_sales_rank,
        category_revenue_rank,
        ROUND((category_sales_percentile * 100)::NUMERIC, 2) AS category_sales_percentile,
        ROUND((category_revenue_percentile * 100)::NUMERIC, 2) AS category_revenue_percentile,
        category_size
    FROM category_ranks
),

seller_metrics AS (
    -- Seller distribution for each product
    WITH product_sellers AS (
        SELECT
            oi.product_id,
            oi.seller_id,
            COUNT(*) AS units_sold_by_seller,
            RANK() OVER (PARTITION BY oi.product_id ORDER BY COUNT(*) DESC) AS seller_rank
        FROM order_items oi
        JOIN orders o ON oi.order_id = o.order_id
        WHERE o.order_status = 'delivered'
        GROUP BY oi.product_id, oi.seller_id
    ),
    top_sellers AS (
        SELECT
            product_id,
            seller_id AS top_seller_id,
            units_sold_by_seller AS top_seller_units
        FROM product_sellers
        WHERE seller_rank = 1
    )
    SELECT
        ps.product_id,
        COUNT(DISTINCT ps.seller_id) AS unique_sellers_count,
        ROUND((MAX(ps.units_sold_by_seller)::NUMERIC / NULLIF(SUM(ps.units_sold_by_seller), 0)), 4) AS seller_concentration_index,
        ts.top_seller_id,
        ts.top_seller_units,
        ROUND((ts.top_seller_units::NUMERIC / NULLIF(SUM(ps.units_sold_by_seller), 0) * 100), 2) AS top_seller_share
    FROM product_sellers ps
    LEFT JOIN top_sellers ts ON ps.product_id = ts.product_id
    GROUP BY ps.product_id, ts.top_seller_id, ts.top_seller_units
),

customer_metrics AS (
    -- Customer demographics and repeat purchases
    WITH product_customers AS (
        SELECT
            oi.product_id,
            c.customer_unique_id,
            c.customer_state,
            COUNT(*) AS purchase_count
        FROM order_items oi
        JOIN orders o ON oi.order_id = o.order_id
        JOIN customers c ON o.customer_id = c.customer_id
        WHERE o.order_status = 'delivered'
        GROUP BY oi.product_id, c.customer_unique_id, c.customer_state
    ),
    customer_first_order AS (
        SELECT
            c.customer_unique_id,
            MIN(o.order_purchase_timestamp) AS first_order_date
        FROM customers c
        JOIN orders o ON c.customer_id = o.customer_id
        WHERE o.order_status = 'delivered'
        GROUP BY c.customer_unique_id
    ),
    state_counts AS (
        SELECT
            product_id,
            customer_state,
            COUNT(DISTINCT customer_unique_id) AS customer_count,
            RANK() OVER (PARTITION BY product_id ORDER BY COUNT(DISTINCT customer_unique_id) DESC) AS state_rank
        FROM product_customers
        GROUP BY product_id, customer_state
    )
    SELECT
        pc.product_id,
        COUNT(DISTINCT pc.customer_unique_id) AS unique_customers,
        COUNT(DISTINCT pc.customer_state) AS customer_states_count,
        (SELECT customer_state FROM state_counts WHERE product_id = pc.product_id AND state_rank = 1 LIMIT 1) AS top_customer_state,
        ROUND((SUM(CASE WHEN pc.purchase_count > 1 THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(DISTINCT pc.customer_unique_id), 0) * 100), 2) AS repeat_purchase_rate,
        ROUND((COUNT(DISTINCT CASE
            WHEN o.order_purchase_timestamp = cfo.first_order_date THEN pc.customer_unique_id
        END)::NUMERIC / NULLIF(COUNT(DISTINCT pc.customer_unique_id), 0) * 100), 2) AS new_customer_percent
    FROM product_customers pc
    JOIN orders o ON o.customer_id IN (SELECT customer_id FROM customers WHERE customer_unique_id = pc.customer_unique_id)
    LEFT JOIN customer_first_order cfo ON pc.customer_unique_id = cfo.customer_unique_id
    GROUP BY pc.product_id
),

review_metrics AS (
    -- Review and sentiment analysis
    SELECT
        oi.product_id,
        COUNT(r.review_id) AS total_reviews,
        AVG(r.review_score) AS avg_review_score,
        SUM(CASE WHEN r.review_score = 5 THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(r.review_id), 0) AS five_star_percent,
        SUM(CASE WHEN r.review_score = 1 THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(r.review_id), 0) AS one_star_percent,
        COUNT(r.review_id)::NUMERIC / NULLIF(COUNT(DISTINCT oi.order_id), 0) AS review_rate,
        AVG(EXTRACT(DAY FROM r.review_creation_date - o.order_purchase_timestamp)) AS avg_days_to_review,
        SUM(CASE WHEN r.review_comment_message IS NOT NULL THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(r.review_id), 0) AS comment_rate
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    LEFT JOIN order_reviews r ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY oi.product_id
),

delivery_metrics AS (
    -- Delivery performance per product
    SELECT
        oi.product_id,
        AVG(EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_purchase_timestamp)) AS avg_delivery_time,
        AVG(EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_estimated_delivery_date)) AS avg_delivery_vs_estimated,
        SUM(CASE WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(*), 0) AS on_time_delivery_rate,
        SUM(CASE WHEN o.order_status = 'canceled' THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(*), 0) AS cancellation_rate
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
        OR o.order_status = 'canceled'
    GROUP BY oi.product_id
),

category_price_comparison AS (
    -- Price relative to category average
    WITH category_avg_prices AS (
        SELECT
            p.product_category_name,
            AVG(sm.avg_price) AS category_avg_price
        FROM products p
        JOIN sales_metrics sm ON p.product_id = sm.product_id
        GROUP BY p.product_category_name
    )
    SELECT
        p.product_id,
        ROUND((sm.avg_price / NULLIF(cap.category_avg_price, 0) * 100)::NUMERIC, 2) AS relative_category_price
    FROM products p
    JOIN sales_metrics sm ON p.product_id = sm.product_id
    LEFT JOIN category_avg_prices cap ON p.product_category_name = cap.product_category_name
)

-- Final SELECT combining all metrics
SELECT
    -- Product identifiers and basic attributes
    pb.product_id,
    pb.product_category_name,
    pb.product_weight_g,
    pb.product_length_cm,
    pb.product_height_cm,
    pb.product_width_cm,
    pb.product_volume_cm3,
    pb.product_photos_qty,

    -- Sales metrics
    COALESCE(sm.total_orders, 0) AS total_orders,
    COALESCE(sm.total_units_sold, 0) AS total_units_sold,
    sm.first_order_date,
    sm.last_order_date,
    COALESCE(sm.product_lifetime_days, 0) AS product_lifetime_days,
    ROUND(COALESCE(sm.total_revenue, 0)::NUMERIC, 2) AS total_revenue,
    ROUND(COALESCE(sm.avg_price, 0)::NUMERIC, 2) AS avg_price,
    ROUND(COALESCE(sm.total_freight_value, 0)::NUMERIC, 2) AS total_freight_value,

    -- Performance metrics
    COALESCE(pm.sales_velocity, 0) AS sales_velocity,
    COALESCE(pm.daily_revenue, 0) AS daily_revenue,
    COALESCE(pm.days_since_last_order, 0) AS days_since_last_order,
    COALESCE(pt.recent_vs_overall_price_trend, 0) AS recent_vs_overall_price_trend,

    -- Sales trends
    COALESCE(mt.best_selling_month, 'N/A') AS best_selling_month,
    COALESCE(mt.worst_selling_month, 'N/A') AS worst_selling_month,
    COALESCE(mt.avg_monthly_units, 0) AS avg_monthly_units,
    COALESCE(mt.sales_volatility, 0) AS sales_volatility,
    COALESCE(mt.max_monthly_growth, 0) AS max_monthly_growth,
    COALESCE(mt.min_monthly_growth, 0) AS min_monthly_growth,

    -- Category performance
    COALESCE(cp.category_sales_rank, 999999) AS category_sales_rank,
    COALESCE(cp.category_revenue_rank, 999999) AS category_revenue_rank,
    COALESCE(cp.category_sales_percentile, 0) AS category_sales_percentile,
    COALESCE(cp.category_revenue_percentile, 0) AS category_revenue_percentile,
    COALESCE(cp.category_size, 0) AS category_size,

    -- Seller metrics
    COALESCE(selm.unique_sellers_count, 0) AS unique_sellers_count,
    COALESCE(selm.seller_concentration_index, 0) AS seller_concentration_index,
    selm.top_seller_id,
    COALESCE(selm.top_seller_units, 0) AS top_seller_units,
    COALESCE(selm.top_seller_share, 0) AS top_seller_share,

    -- Customer demographics
    COALESCE(cm.unique_customers, 0) AS unique_customers,
    COALESCE(cm.customer_states_count, 0) AS customer_states_count,
    COALESCE(cm.top_customer_state, 'N/A') AS top_customer_state,
    COALESCE(cm.repeat_purchase_rate, 0) AS repeat_purchase_rate,
    COALESCE(cm.new_customer_percent, 0) AS new_customer_percent,

    -- Review metrics
    COALESCE(rm.total_reviews, 0) AS total_reviews,
    ROUND(COALESCE(rm.avg_review_score, 0)::NUMERIC, 2) AS avg_review_score,
    ROUND(COALESCE(rm.five_star_percent * 100, 0)::NUMERIC, 2) AS five_star_percent,
    ROUND(COALESCE(rm.one_star_percent * 100, 0)::NUMERIC, 2) AS one_star_percent,
    CASE
        WHEN COALESCE(rm.avg_review_score, 0) >= 4 THEN 'Positive'
        WHEN COALESCE(rm.avg_review_score, 0) >= 3 THEN 'Neutral'
        WHEN COALESCE(rm.avg_review_score, 0) > 0 THEN 'Negative'
        ELSE 'No Reviews'
    END AS product_sentiment,
    ROUND(COALESCE(rm.review_rate * 100, 0)::NUMERIC, 2) AS review_rate,
    ROUND(COALESCE(rm.avg_days_to_review, 0)::NUMERIC, 2) AS avg_days_to_review,
    ROUND(COALESCE(rm.comment_rate * 100, 0)::NUMERIC, 2) AS comment_rate,

    -- Pricing analysis
    ROUND(COALESCE(sm.min_price, 0)::NUMERIC, 2) AS min_price,
    ROUND(COALESCE(sm.max_price, 0)::NUMERIC, 2) AS max_price,
    ROUND(CASE
        WHEN COALESCE(pb.product_weight_g, 0) > 0
        THEN (COALESCE(sm.avg_price, 0) / (pb.product_weight_g / 1000.0))
        ELSE 0
    END::NUMERIC, 2) AS price_per_kg,
    COALESCE(cpc.relative_category_price, 0) AS relative_category_price,

    -- Delivery performance
    ROUND(COALESCE(dm.avg_delivery_time, 0)::NUMERIC, 2) AS avg_delivery_time,
    ROUND(COALESCE(dm.avg_delivery_vs_estimated, 0)::NUMERIC, 2) AS avg_delivery_vs_estimated,
    ROUND(COALESCE(dm.on_time_delivery_rate * 100, 0)::NUMERIC, 2) AS on_time_delivery_rate,
    ROUND(COALESCE(dm.cancellation_rate * 100, 0)::NUMERIC, 2) AS cancellation_rate,

    -- Time metrics
    CURRENT_TIMESTAMP AS etl_timestamp

FROM product_base pb
LEFT JOIN sales_metrics sm ON pb.product_id = sm.product_id
LEFT JOIN performance_metrics pm ON pb.product_id = pm.product_id
LEFT JOIN price_trends pt ON pb.product_id = pt.product_id
LEFT JOIN monthly_trends mt ON pb.product_id = mt.product_id
LEFT JOIN category_performance cp ON pb.product_id = cp.product_id
LEFT JOIN seller_metrics selm ON pb.product_id = selm.product_id
LEFT JOIN customer_metrics cm ON pb.product_id = cm.product_id
LEFT JOIN review_metrics rm ON pb.product_id = rm.product_id
LEFT JOIN delivery_metrics dm ON pb.product_id = dm.product_id
LEFT JOIN category_price_comparison cpc ON pb.product_id = cpc.product_id;

-- ================================================================
-- CREATE INDEXES FOR PERFORMANCE
-- ================================================================

CREATE INDEX idx_product_summary_product_id ON product_summary(product_id);
CREATE INDEX idx_product_summary_category ON product_summary(product_category_name);
CREATE INDEX idx_product_summary_total_revenue ON product_summary(total_revenue);
CREATE INDEX idx_product_summary_total_orders ON product_summary(total_orders);
CREATE INDEX idx_product_summary_sentiment ON product_summary(product_sentiment);
CREATE INDEX idx_product_summary_category_rank ON product_summary(category_sales_rank);

-- ================================================================
-- VERIFICATION QUERIES
-- ================================================================

-- Count total products
SELECT COUNT(*) AS total_products FROM product_summary;

-- Top 20 products by revenue
SELECT
    product_id,
    product_category_name,
    total_orders,
    total_units_sold,
    total_revenue,
    avg_review_score,
    product_sentiment
FROM product_summary
ORDER BY total_revenue DESC
LIMIT 20;

-- Product sentiment distribution
SELECT
    product_sentiment,
    COUNT(*) AS product_count,
    ROUND(AVG(total_revenue), 2) AS avg_revenue
FROM product_summary
GROUP BY product_sentiment
ORDER BY product_count DESC;

-- Top performers by category
WITH ranked_products AS (
    SELECT
        product_category_name,
        product_id,
        total_revenue,
        total_orders,
        avg_review_score,
        ROW_NUMBER() OVER (PARTITION BY product_category_name ORDER BY total_revenue DESC) AS rank
    FROM product_summary
)
SELECT
    product_category_name,
    product_id,
    total_revenue,
    total_orders,
    avg_review_score
FROM ranked_products
WHERE rank <= 3
ORDER BY product_category_name, rank;
