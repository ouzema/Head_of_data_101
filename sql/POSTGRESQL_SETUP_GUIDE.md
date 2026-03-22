# PostgreSQL Database Setup Guide for Olist E-Commerce Data

This guide will walk you through setting up the Olist e-commerce database in PostgreSQL using pgAdmin4.

---

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Method 1: Using SQL Script with COPY Commands](#method-1-using-sql-script-with-copy-commands)
3. [Method 2: Using pgAdmin4 GUI Import](#method-2-using-pgadmin4-gui-import)
4. [Verification](#verification)
5. [Running the Basic SQL Queries](#running-the-basic-sql-queries)
6. [Troubleshooting](#troubleshooting)

---

## 🔧 Prerequisites

- PostgreSQL installed (version 12 or higher recommended)
- pgAdmin4 installed
- CSV files located in `/workspace/data/olist_datasets/`

### CSV Files Required:
- `olist_customers_dataset.csv`
- `olist_sellers_dataset.csv`
- `olist_products_dataset.csv`
- `olist_orders_dataset.csv`
- `olist_order_items_dataset.csv`
- `olist_order_reviews_dataset.csv`
- `olist_order_payments_dataset.csv`
- `olist_geolocation_dataset.csv`
- `product_category_name_translation.csv`

---

## 🚀 Method 1: Using SQL Script with COPY Commands

This method is faster and more automated, but requires file system access.

### Step 1: Create Database

1. Open pgAdmin4
2. Right-click on "Databases" in the left sidebar
3. Select **Create → Database**
4. Enter name: `olist_ecommerce`
5. Click **Save**

### Step 2: Run the Setup Script

1. Right-click on `olist_ecommerce` database
2. Select **Query Tool**
3. Open the file: `sql/create_olist_database.sql`
4. **IMPORTANT**: Update all file paths in the `\COPY` commands to match your system:

   **For Windows:**
   ```sql
   \COPY customers FROM 'C:/workspace/data/olist_datasets/olist_customers_dataset.csv' ...
   ```

   **For Linux/Mac:**
   ```sql
   \COPY customers FROM '/workspace/data/olist_datasets/olist_customers_dataset.csv' ...
   ```

5. Execute the entire script (press **F5** or click ⚡ Execute)

### Step 3: Verify

The script will automatically run verification queries at the end. Check that row counts match expected values.

---

## 🖱️ Method 2: Using pgAdmin4 GUI Import

This method uses pgAdmin4's graphical interface and works when you don't have direct file system access.

### Step 1: Create Database

1. Open pgAdmin4
2. Right-click on "Databases" → **Create → Database**
3. Name: `olist_ecommerce`
4. Click **Save**

### Step 2: Create Tables

1. Right-click on `olist_ecommerce` → **Query Tool**
2. Open and execute: `sql/create_olist_database_pgadmin_gui.sql`
3. This creates all table structures and indexes

### Step 3: Import CSV Files

**⚠️ CRITICAL: Import in this exact order to respect foreign key constraints!**

For each table below:
1. In pgAdmin4 left panel, navigate to: `olist_ecommerce → Schemas → public → Tables`
2. Right-click the table name → **Import/Export Data**
3. Configure import settings:
   - **Import/Export**: Toggle to **Import**
   - **Filename**: Browse to the CSV file
   - **Format**: `csv`
   - **Header**: Toggle **ON** (Yes)
   - **Delimiter**: `,` (comma)
   - **Quote**: `"` (double quote)
   - **Escape**: `"` (double quote)
   - **NULL Strings**: (leave empty)
4. Click **OK**

#### Import Order:

| Order | Table Name | CSV File | Expected Rows |
|-------|------------|----------|---------------|
| 1️⃣ | `customers` | `olist_customers_dataset.csv` | 99,441 |
| 2️⃣ | `sellers` | `olist_sellers_dataset.csv` | 3,095 |
| 3️⃣ | `product_category_translation` | `product_category_name_translation.csv` | 71 |
| 4️⃣ | `products` | `olist_products_dataset.csv` | 32,951 |
| 5️⃣ | `orders` | `olist_orders_dataset.csv` | 99,441 |
| 6️⃣ | `order_items` | `olist_order_items_dataset.csv` | 112,650 |
| 7️⃣ | `order_reviews` | `olist_order_reviews_dataset.csv` | 104,719 |
| 8️⃣ | `order_payments` | `olist_order_payments_dataset.csv` | 103,886 |
| 9️⃣ | `geolocation` | `olist_geolocation_dataset.csv` | 1,000,163 |

### Step 4: Verify Import

Run this query in Query Tool:

```sql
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
```

Compare results with expected row counts above.

---

## ✅ Verification

### Quick Health Checks

Run these queries to verify data integrity:

```sql
-- Check order status distribution
SELECT order_status, COUNT(*) as count
FROM orders
GROUP BY order_status
ORDER BY count DESC;

-- Check top product categories
SELECT
    p.product_category_name,
    pct.product_category_name_english,
    COUNT(DISTINCT oi.order_id) as order_count
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct
    ON p.product_category_name = pct.product_category_name
GROUP BY p.product_category_name, pct.product_category_name_english
ORDER BY order_count DESC
LIMIT 10;

-- Check for orphaned records (should return 0)
SELECT COUNT(*)
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;
```

### Expected Results:

- **Order statuses**: delivered, shipped, canceled, processing, invoiced, created, unavailable
- **Top category**: cama_mesa_banho (bed_bath_table)
- **No orphaned records**

---

## 📝 Running the Basic SQL Queries

After setting up the database, you can practice SQL with the exercises:

1. Open: `sql/1-basics/basics_postgresql.sql`
2. Run each query in pgAdmin4 Query Tool
3. Compare results with expected outcomes

### Query 1: Order Status Values
```sql
SELECT DISTINCT order_status FROM orders ORDER BY order_status;
```

### Query 2: Last 5 Delivered Orders
```sql
SELECT c.customer_id, c.customer_unique_id, c.customer_city
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
ORDER BY o.order_purchase_timestamp DESC
LIMIT 5;
```

### Query 3: São Paulo Indicator
```sql
SELECT customer_id, customer_city, customer_state,
    CASE WHEN customer_state = 'SP' THEN 1 ELSE 0 END AS is_sp
FROM customers;
```

### Query 4: Product Categories per Order
```sql
SELECT o.order_id, p.product_category_name, pct.product_category_name_english
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation pct
    ON p.product_category_name = pct.product_category_name;
```

---

## 🔧 Troubleshooting

### Issue: Foreign Key Constraint Errors

**Problem**: Error like `violates foreign key constraint`

**Solution**:
- You must import tables in the exact order specified
- Make sure parent tables (customers, sellers, products) are loaded before child tables (orders, order_items)

### Issue: Permission Denied on COPY

**Problem**: `could not open file for reading: Permission denied`

**Solution**:
- Use Method 2 (GUI Import) instead
- OR grant PostgreSQL read permissions to the CSV directory
- OR move CSV files to PostgreSQL's data directory

### Issue: Timestamp Format Errors

**Problem**: `invalid input syntax for type timestamp`

**Solution**:
- The CSVs use format: `YYYY-MM-DD HH:MI:SS`
- Make sure your PostgreSQL `datestyle` is set to ISO
- Check: `SHOW datestyle;`
- Set if needed: `SET datestyle = 'ISO, MDY';`

### Issue: NULL Values in NOT NULL Columns

**Problem**: Some orders have NULL `order_approved_at`

**Solution**:
- This is expected for canceled/unavailable orders
- The schema allows NULLs in timestamp columns (except purchase_timestamp)

### Issue: Import Stops at Certain Row

**Problem**: Import fails partway through

**Solution**:
- Check for encoding issues (CSVs should be UTF-8)
- Look for data quality issues in that specific row
- Try importing a subset first to isolate the problem

### Issue: Duplicate Key Violations

**Problem**: `duplicate key value violates unique constraint`

**Solution**:
- Truncate the table: `TRUNCATE TABLE table_name CASCADE;`
- Re-import the CSV
- Ensure you're not importing the same file twice

---

## 📊 Database Schema Overview

```
customers (99,441 rows)
    ├── PK: customer_id
    └── customer_unique_id, zip, city, state

sellers (3,095 rows)
    ├── PK: seller_id
    └── zip, city, state

product_category_translation (71 rows)
    ├── PK: product_category_name (Portuguese)
    └── product_category_name_english

products (32,951 rows)
    ├── PK: product_id
    ├── FK: product_category_name → product_category_translation
    └── dimensions, weight, photos

orders (99,441 rows)
    ├── PK: order_id
    ├── FK: customer_id → customers
    └── status, purchase_timestamp, delivery dates

order_items (112,650 rows)
    ├── PK: (order_id, order_item_id)
    ├── FK: order_id → orders
    ├── FK: product_id → products
    ├── FK: seller_id → sellers
    └── price, freight_value, shipping_limit

order_reviews (104,719 rows)
    ├── PK: review_id
    ├── FK: order_id → orders
    └── score (1-5), title, message, dates

order_payments (103,886 rows)
    ├── PK: (order_id, payment_sequential)
    ├── FK: order_id → orders
    └── type, installments, value

geolocation (1,000,163 rows)
    └── zip_prefix, lat, lng, city, state
```

---

## 🎯 Next Steps

After successful setup:

1. ✅ Complete SQL exercises in `sql/1-basics/`
2. ✅ Move to aggregates: `sql/2-aggregates/`
3. ✅ Advanced queries: `sql/3-advanced/`
4. ✅ Build analytical models: `sql/bonus-models/`

---

## 📚 Additional Resources

- **PostgreSQL Documentation**: https://www.postgresql.org/docs/
- **pgAdmin4 Documentation**: https://www.pgadmin.org/docs/
- **Olist Dataset on Kaggle**: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

---

**Happy Querying! 🚀**
