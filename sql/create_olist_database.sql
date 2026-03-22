-- ================================================================
-- OLIST E-COMMERCE DATABASE - PostgreSQL Setup Script
-- ================================================================
-- This script creates all tables and loads data from CSV files
-- Run this in pgAdmin4 or psql to set up the complete database
-- ================================================================

-- Create database (run this separately if needed)
-- CREATE DATABASE olist_ecommerce;
-- \c olist_ecommerce;

-- Drop existing tables if they exist (optional - uncomment if needed)
-- DROP TABLE IF EXISTS order_payments CASCADE;
-- DROP TABLE IF EXISTS order_reviews CASCADE;
-- DROP TABLE IF EXISTS order_items CASCADE;
-- DROP TABLE IF EXISTS orders CASCADE;
-- DROP TABLE IF EXISTS products CASCADE;
-- DROP TABLE IF EXISTS sellers CASCADE;
-- DROP TABLE IF EXISTS customers CASCADE;
-- DROP TABLE IF EXISTS geolocation CASCADE;
-- DROP TABLE IF EXISTS product_category_translation CASCADE;

-- ================================================================
-- 1. CUSTOMERS TABLE
-- ================================================================
CREATE TABLE customers (
    customer_id VARCHAR(255) PRIMARY KEY,
    customer_unique_id VARCHAR(255) NOT NULL,
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(255),
    customer_state VARCHAR(2)
);

COMMENT ON TABLE customers IS 'Customer dimension table with unique identifiers and location';
COMMENT ON COLUMN customers.customer_id IS 'Unique identifier for each order (one customer can have multiple customer_ids)';
COMMENT ON COLUMN customers.customer_unique_id IS 'Unique identifier for the actual customer (same person across orders)';
COMMENT ON COLUMN customers.customer_state IS 'Two-letter state code (e.g., SP, RJ, MG)';

-- ================================================================
-- 2. SELLERS TABLE
-- ================================================================
CREATE TABLE sellers (
    seller_id VARCHAR(255) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city VARCHAR(255),
    seller_state VARCHAR(2)
);

COMMENT ON TABLE sellers IS 'Seller dimension table with location information';

-- ================================================================
-- 3. PRODUCT CATEGORY TRANSLATION TABLE
-- ================================================================
CREATE TABLE product_category_translation (
    product_category_name VARCHAR(255) PRIMARY KEY,
    product_category_name_english VARCHAR(255)
);

COMMENT ON TABLE product_category_translation IS 'Translation of Portuguese category names to English';

-- ================================================================
-- 4. PRODUCTS TABLE
-- ================================================================
CREATE TABLE products (
    product_id VARCHAR(255) PRIMARY KEY,
    product_category_name VARCHAR(255),
    product_name_lenght INTEGER,
    product_description_lenght INTEGER,
    product_photos_qty INTEGER,
    product_weight_g INTEGER,
    product_length_cm INTEGER,
    product_height_cm INTEGER,
    product_width_cm INTEGER,
    FOREIGN KEY (product_category_name) REFERENCES product_category_translation(product_category_name)
);

COMMENT ON TABLE products IS 'Product dimension table with physical attributes';
COMMENT ON COLUMN products.product_name_lenght IS 'Length of product name in characters';
COMMENT ON COLUMN products.product_description_lenght IS 'Length of product description in characters';

-- ================================================================
-- 5. ORDERS TABLE
-- ================================================================
CREATE TABLE orders (
    order_id VARCHAR(255) PRIMARY KEY,
    customer_id VARCHAR(255) NOT NULL,
    order_status VARCHAR(50) NOT NULL,
    order_purchase_timestamp TIMESTAMP NOT NULL,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

COMMENT ON TABLE orders IS 'Orders fact table with status and timestamps';
COMMENT ON COLUMN orders.order_status IS 'Status: delivered, shipped, canceled, processing, etc.';
COMMENT ON COLUMN orders.order_approved_at IS 'When payment was approved (NULL for canceled orders)';

-- ================================================================
-- 6. ORDER ITEMS TABLE
-- ================================================================
CREATE TABLE order_items (
    order_id VARCHAR(255) NOT NULL,
    order_item_id INTEGER NOT NULL,
    product_id VARCHAR(255) NOT NULL,
    seller_id VARCHAR(255) NOT NULL,
    shipping_limit_date TIMESTAMP,
    price DECIMAL(10, 2),
    freight_value DECIMAL(10, 2),
    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (seller_id) REFERENCES sellers(seller_id)
);

COMMENT ON TABLE order_items IS 'Order line items with product, seller, and pricing details';
COMMENT ON COLUMN order_items.order_item_id IS 'Sequential number identifying item within order';
COMMENT ON COLUMN order_items.freight_value IS 'Shipping cost for this item';

-- ================================================================
-- 7. ORDER REVIEWS TABLE
-- ================================================================
CREATE TABLE order_reviews (
    review_id VARCHAR(255) PRIMARY KEY,
    order_id VARCHAR(255) NOT NULL,
    review_score INTEGER CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date TIMESTAMP,
    review_answer_timestamp TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

COMMENT ON TABLE order_reviews IS 'Customer reviews with scores and optional comments';
COMMENT ON COLUMN order_reviews.review_score IS 'Rating from 1 to 5 stars';
COMMENT ON COLUMN order_reviews.review_answer_timestamp IS 'When seller responded to review';

-- ================================================================
-- 8. ORDER PAYMENTS TABLE
-- ================================================================
CREATE TABLE order_payments (
    order_id VARCHAR(255) NOT NULL,
    payment_sequential INTEGER NOT NULL,
    payment_type VARCHAR(50),
    payment_installments INTEGER,
    payment_value DECIMAL(10, 2),
    PRIMARY KEY (order_id, payment_sequential),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

COMMENT ON TABLE order_payments IS 'Payment details - orders can have multiple payments';
COMMENT ON COLUMN order_payments.payment_sequential IS 'Sequential number for multiple payments per order';
COMMENT ON COLUMN order_payments.payment_type IS 'Type: credit_card, boleto, debit_card, voucher';
COMMENT ON COLUMN order_payments.payment_installments IS 'Number of installments for payment';

-- ================================================================
-- 9. GEOLOCATION TABLE
-- ================================================================
CREATE TABLE geolocation (
    geolocation_zip_code_prefix VARCHAR(10),
    geolocation_lat DECIMAL(10, 8),
    geolocation_lng DECIMAL(11, 8),
    geolocation_city VARCHAR(255),
    geolocation_state VARCHAR(2)
);

COMMENT ON TABLE geolocation IS 'Geographic coordinates for Brazilian zip codes';
COMMENT ON COLUMN geolocation.geolocation_lat IS 'Latitude coordinate';
COMMENT ON COLUMN geolocation.geolocation_lng IS 'Longitude coordinate';

-- ================================================================
-- CREATE INDEXES FOR PERFORMANCE
-- ================================================================

-- Customer indexes
CREATE INDEX idx_customers_unique_id ON customers(customer_unique_id);
CREATE INDEX idx_customers_state ON customers(customer_state);
CREATE INDEX idx_customers_city ON customers(customer_city);

-- Order indexes
CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_orders_status ON orders(order_status);
CREATE INDEX idx_orders_purchase_timestamp ON orders(order_purchase_timestamp);
CREATE INDEX idx_orders_delivered_date ON orders(order_delivered_customer_date);

-- Order items indexes
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_order_items_seller_id ON order_items(seller_id);

-- Product indexes
CREATE INDEX idx_products_category ON products(product_category_name);

-- Review indexes
CREATE INDEX idx_reviews_order_id ON order_reviews(order_id);
CREATE INDEX idx_reviews_score ON order_reviews(review_score);

-- Payment indexes
CREATE INDEX idx_payments_type ON order_payments(payment_type);

-- Geolocation indexes
CREATE INDEX idx_geolocation_zip ON geolocation(geolocation_zip_code_prefix);
CREATE INDEX idx_geolocation_state ON geolocation(geolocation_state);

-- ================================================================
-- LOAD DATA FROM CSV FILES
-- ================================================================
-- IMPORTANT: Update the file paths to match your system
-- For Windows: Use forward slashes or double backslashes
-- Example: 'C:/Users/YourName/workspace/data/olist_datasets/...'
-- For Linux/Mac: Use absolute paths
-- Example: '/home/user/workspace/data/olist_datasets/...'
-- ================================================================

-- Load customers
\COPY customers FROM '/workspace/data/olist_datasets/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load sellers
\COPY sellers FROM '/workspace/data/olist_datasets/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load product category translation
\COPY product_category_translation FROM '/workspace/data/olist_datasets/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load products
\COPY products FROM '/workspace/data/olist_datasets/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load orders
\COPY orders FROM '/workspace/data/olist_datasets/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load order items
\COPY order_items FROM '/workspace/data/olist_datasets/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load order reviews
\COPY order_reviews FROM '/workspace/data/olist_datasets/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load order payments
\COPY order_payments FROM '/workspace/data/olist_datasets/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load geolocation
\COPY geolocation FROM '/workspace/data/olist_datasets/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- ================================================================
-- VERIFY DATA LOAD
-- ================================================================

SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL
SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL
SELECT 'product_category_translation', COUNT(*) FROM product_category_translation
ORDER BY table_name;

-- ================================================================
-- EXPECTED COUNTS (for verification)
-- ================================================================
-- customers: 99,441
-- sellers: 3,095
-- products: 32,951
-- orders: 99,441
-- order_items: 112,650
-- order_reviews: 104,719
-- order_payments: 103,886
-- geolocation: 1,000,163
-- product_category_translation: 71
-- ================================================================

-- Show order status distribution
SELECT order_status, COUNT(*) as count
FROM orders
GROUP BY order_status
ORDER BY count DESC;

-- Show top 10 product categories
SELECT
    p.product_category_name,
    pct.product_category_name_english,
    COUNT(DISTINCT oi.order_id) as order_count
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct ON p.product_category_name = pct.product_category_name
GROUP BY p.product_category_name, pct.product_category_name_english
ORDER BY order_count DESC
LIMIT 10;

VACUUM ANALYZE;

-- ================================================================
-- END OF SCRIPT
-- ================================================================
