-- ================================================================
-- DATA LOADING SCRIPT FOR pgAdmin4
-- ================================================================
-- This script uses SQL COPY instead of \COPY
-- NOTE: This requires superuser privileges (postgres user)
-- If you don't have superuser, use the GUI Import method instead
-- ================================================================

-- IMPORTANT: Update these paths to match your system!
-- For Windows: Use forward slashes like 'C:/Users/...'
-- For Mac: Use your actual path like '/Users/ouzema/...'

-- 1. Load customers (no dependencies)
COPY customers FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_customers_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 2. Load sellers (no dependencies)
COPY sellers FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_sellers_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 3. Load product category translation (no dependencies)
COPY product_category_translation FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/product_category_name_translation.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 4. Load products (depends on: product_category_translation)
COPY products FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_products_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 5. Load orders (depends on: customers) ⚠️ MUST BE BEFORE order_items!
COPY orders FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_orders_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 6. Load order items (depends on: orders, products, sellers)
COPY order_items FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_order_items_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 7. Load order reviews (depends on: orders)
COPY order_reviews FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_order_reviews_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 8. Load order payments (depends on: orders)
COPY order_payments FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_order_payments_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- 9. Load geolocation (no dependencies)
COPY geolocation FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_geolocation_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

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
