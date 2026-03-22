-- ================================================================
-- OLIST E-COMMERCE DATABASE - PostgreSQL Setup Script
-- FOR pgAdmin4 GUI Import
-- ================================================================
-- This version creates tables WITHOUT using \COPY commands
-- Use pgAdmin4's Import/Export tool to load CSV files manually
-- ================================================================

-- ================================================================
-- STEP 1: CREATE DATABASE (Do this first in pgAdmin4)
-- ================================================================
-- Right-click "Databases" → Create → Database
-- Database name: olist_ecommerce
-- Then connect to it and run the rest of this script
-- ================================================================

-- Drop existing tables if they exist (optional - uncomment if needed)
DROP TABLE IF EXISTS order_payments CASCADE;
DROP TABLE IF EXISTS order_reviews CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS sellers CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS geolocation CASCADE;
DROP TABLE IF EXISTS product_category_translation CASCADE;

-- ================================================================
-- STEP 2: CREATE ALL TABLES
-- ================================================================

-- 1. CUSTOMERS TABLE
CREATE TABLE customers (
    customer_id VARCHAR(255) PRIMARY KEY,
    customer_unique_id VARCHAR(255) NOT NULL,
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(255),
    customer_state VARCHAR(2)
);

-- 2. SELLERS TABLE
CREATE TABLE sellers (
    seller_id VARCHAR(255) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city VARCHAR(255),
    seller_state VARCHAR(2)
);

-- 3. PRODUCT CATEGORY TRANSLATION TABLE (Must load this before products!)
CREATE TABLE product_category_translation (
    product_category_name VARCHAR(255) PRIMARY KEY,
    product_category_name_english VARCHAR(255)
);

-- 4. PRODUCTS TABLE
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

-- 5. ORDERS TABLE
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

-- 6. ORDER ITEMS TABLE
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

-- 7. ORDER REVIEWS TABLE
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

-- 8. ORDER PAYMENTS TABLE
CREATE TABLE order_payments (
    order_id VARCHAR(255) NOT NULL,
    payment_sequential INTEGER NOT NULL,
    payment_type VARCHAR(50),
    payment_installments INTEGER,
    payment_value DECIMAL(10, 2),
    PRIMARY KEY (order_id, payment_sequential),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- 9. GEOLOCATION TABLE
CREATE TABLE geolocation (
    geolocation_zip_code_prefix VARCHAR(10),
    geolocation_lat DECIMAL(10, 8),
    geolocation_lng DECIMAL(11, 8),
    geolocation_city VARCHAR(255),
    geolocation_state VARCHAR(2)
);

-- ================================================================
-- STEP 3: CREATE INDEXES FOR PERFORMANCE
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
-- STEP 4: IMPORT CSV FILES USING pgAdmin4 GUI
-- ================================================================
-- IMPORTANT: Import tables in this exact order to respect foreign keys!
--
-- For each table:
-- 1. Right-click the table name → Import/Export Data
-- 2. Toggle "Import" option to ON
-- 3. Select the corresponding CSV file
-- 4. Format: csv
-- 5. Header: YES
-- 6. Delimiter: , (comma)
-- 7. Click OK
--
-- IMPORT ORDER (CRITICAL - Must follow this order!):
--
-- 1. customers                      → olist_customers_dataset.csv
-- 2. sellers                         → olist_sellers_dataset.csv
-- 3. product_category_translation    → product_category_name_translation.csv
-- 4. products                        → olist_products_dataset.csv
-- 5. orders                          → olist_orders_dataset.csv
-- 6. order_items                     → olist_order_items_dataset.csv
-- 7. order_reviews                   → olist_order_reviews_dataset.csv
-- 8. order_payments                  → olist_order_payments_dataset.csv
-- 9. geolocation                     → olist_geolocation_dataset.csv
--
-- ================================================================

-- ================================================================
-- STEP 5: VERIFY DATA LOAD (Run after importing all CSV files)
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

-- Optimize database
VACUUM ANALYZE;

-- ================================================================
-- TROUBLESHOOTING TIPS
-- ================================================================
--
-- If you get foreign key errors during import:
-- 1. Make sure you imported tables in the correct order (see STEP 4)
-- 2. Check that parent tables have data before importing child tables
--
-- If timestamps fail to import:
-- 1. In pgAdmin import dialog, try setting NULL strings to empty
-- 2. Or temporarily remove NOT NULL constraints, import, then add back
--
-- If you need to re-import a table:
-- 1. TRUNCATE TABLE table_name CASCADE; (be careful with CASCADE!)
-- 2. Then re-import the CSV file
--
-- ================================================================
