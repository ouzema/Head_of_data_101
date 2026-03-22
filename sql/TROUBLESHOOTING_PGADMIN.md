# pgAdmin4 Import Troubleshooting Guide

## 🚨 Common Issues & Solutions

---

## Issue 1: `\COPY` Syntax Error in pgAdmin4

### ❌ Error Message:
```
ERROR: syntax error at or near "\"
LINE 3: \COPY customers FROM '/Users/...
```

### 🔍 **Why This Happens:**
- `\COPY` is a **psql meta-command** (command-line tool only)
- pgAdmin4 Query Tool only accepts **SQL commands**, not meta-commands
- It's like trying to use a Bash command in Python

### ✅ **Solutions:**

#### **Solution 1: Use pgAdmin4 GUI Import (EASIEST)**

1. **Right-click** the table (e.g., `customers`) in left panel
2. Select **Import/Export Data...**
3. Configure:
   - Import/Export: **Import** (toggle ON)
   - Filename: Browse to your CSV
   - Format: **csv**
   - Header: **Yes** (toggle ON)
   - Delimiter: `,`
   - Quote: `"`
   - Escape: `"`
4. Click **OK**

**Repeat for all 9 tables in the correct order!**

---

#### **Solution 2: Use SQL COPY Command**

Change `\COPY` to `COPY` (no backslash):

```sql
COPY customers FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_customers_dataset.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');
```

⚠️ **WARNING**: Requires **superuser privileges** (postgres user)

If you get "permission denied", use Solution 1 instead.

---

#### **Solution 3: Use psql Command Line**

Open Terminal and run:

```bash
# Connect to database
psql -U postgres -d olist_ecommerce

# Then run inside psql:
\COPY customers FROM '/Users/ouzema/Albert School/albert-hod-shared/data/olist_datasets/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');
```

---

## Issue 2: Foreign Key Constraint Violation

### ❌ Error Message:
```
ERROR: insert or update on table "order_items" violates foreign key constraint
Key (order_id)=(00010242fe8c5a6d1ba2dd792cb16214) is not present in table "orders"
```

### 🔍 **Why This Happens:**
- You tried to import `order_items` BEFORE importing `orders`
- Foreign key constraints require parent data to exist first
- It's like trying to add a child record before the parent exists

### ✅ **Solution: Import in Correct Order**

**CRITICAL**: You **MUST** import tables in this exact order:

```
Order  Table Name                      Reason
-----  ------------------------------  ------------------------------------------
1️⃣     customers                       No dependencies (standalone)
2️⃣     sellers                         No dependencies (standalone)
3️⃣     product_category_translation    No dependencies (standalone)
4️⃣     products                        Needs: product_category_translation
5️⃣     orders                          Needs: customers ⚠️ BEFORE order_items!
6️⃣     order_items                     Needs: orders, products, sellers
7️⃣     order_reviews                   Needs: orders
8️⃣     order_payments                  Needs: orders
9️⃣     geolocation                     No dependencies (standalone)
```

### 🔄 **If You Already Imported in Wrong Order:**

```sql
-- Clear the problematic table
TRUNCATE TABLE order_items CASCADE;

-- Make sure parent tables have data
SELECT COUNT(*) FROM orders;      -- Should show 99,441
SELECT COUNT(*) FROM products;    -- Should show 32,951
SELECT COUNT(*) FROM sellers;     -- Should show 3,095

-- Then re-import order_items (AFTER orders, products, sellers)
```

---

## Issue 3: Path with Spaces in Windows/Mac

### ❌ Error Message:
```
ERROR: could not open file "/Users/ouzema/Albert" for reading: No such file or directory
```

### 🔍 **Why This Happens:**
- Your path contains spaces: `Albert School`
- SQL interprets this as two separate arguments

### ✅ **Solutions:**

#### **For GUI Import:**
- Just browse to the file - pgAdmin handles spaces automatically

#### **For COPY Command:**
- The path is already in quotes - should work
- If it doesn't, try escaping spaces:

**Mac/Linux:**
```sql
COPY customers FROM '/Users/ouzema/Albert\ School/albert-hod-shared/data/...'
```

**Windows:**
```sql
COPY customers FROM 'C:/Users/ouzema/Albert School/albert-hod-shared/data/...'
```

---

## Issue 4: Permission Denied

### ❌ Error Message:
```
ERROR: could not open file for reading: Permission denied
```

### 🔍 **Why This Happens:**
- PostgreSQL user doesn't have read access to your CSV files
- OR using `COPY` without superuser privileges

### ✅ **Solutions:**

1. **Use GUI Import** - bypasses permission issues
2. **Use `\COPY` in psql** - runs as your user, not postgres user
3. **Grant permissions**:
   ```bash
   # Mac/Linux
   chmod 644 /path/to/csvs/*.csv

   # Or move CSVs to a public location
   ```
4. **Connect as postgres superuser** in pgAdmin4

---

## Issue 5: Timestamp Format Errors

### ❌ Error Message:
```
ERROR: invalid input syntax for type timestamp
```

### ✅ **Solution:**

Set PostgreSQL date style:

```sql
SET datestyle = 'ISO, MDY';

-- Then try import again
```

---

## Issue 6: Missing Categories Error (pc_gamer)

### ❌ Error Message:
```
ERROR: insert or update on table "products" violates foreign key constraint
Key (product_category_name)=(pc_gamer) is not present in table "product_category_translation"
```

### 🔍 **Why This Happens:**
- The `olist_products_dataset.csv` has 75 unique categories
- The `product_category_name_translation.csv` only has 71 categories
- **Missing categories**: `pc_gamer`, `agro_industria_e_comercio`, `portateis_cozinha_e_preparadores_de_alimentos`
- This is a data quality issue in the original Olist dataset

### ✅ **Solution: Add Missing Categories**

**BEFORE importing products, run this:**

```sql
-- Add the 3 missing categories
INSERT INTO product_category_translation (product_category_name, product_category_name_english) VALUES
('pc_gamer', 'pc_gamer'),
('agro_industria_e_comercio', 'agro_industry_and_commerce'),
('portateis_cozinha_e_preparadores_de_alimentos', 'kitchen_portables_and_food_preparers');

-- Verify (should now show 74 categories)
SELECT COUNT(*) FROM product_category_translation;
```

**Then** import the products CSV - it will work!

**Or use the fix script:** Run `sql/fix_missing_categories.sql`

---

## Issue 7: Encoding Errors (Accents in Names)

### ❌ Error Message:
```
ERROR: invalid byte sequence for encoding "UTF8"
```

### ✅ **Solution:**

Make sure CSV encoding is UTF-8:

**In pgAdmin4 Import Dialog:**
- Add: Encoding: `UTF8`

**Or in COPY command:**
```sql
COPY customers FROM '/path/to/file.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
```

---

## 🎯 Recommended Workflow for pgAdmin4

### Step-by-Step Process:

1. **Create Database**
   ```sql
   CREATE DATABASE olist_ecommerce;
   ```

2. **Run Table Creation Script**
   - Open: `sql/create_olist_database_pgadmin_gui.sql`
   - Execute entire script
   - Verify: 9 tables created

3. **Import CSVs Using GUI (One by One)**

   **Table 1: customers**
   - Right-click `customers` → Import/Export Data
   - Import: ON
   - File: `olist_customers_dataset.csv`
   - Format: csv, Header: YES
   - OK
   - Verify: `SELECT COUNT(*) FROM customers;` → 99,441

   **Table 2: sellers**
   - Right-click `sellers` → Import/Export Data
   - File: `olist_sellers_dataset.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM sellers;` → 3,095

   **Table 3: product_category_translation**
   - Right-click `product_category_translation` → Import/Export Data
   - File: `product_category_name_translation.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM product_category_translation;` → 71

   **Table 4: products**
   - Right-click `products` → Import/Export Data
   - File: `olist_products_dataset.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM products;` → 32,951

   **Table 5: orders** ⚠️ **CRITICAL - Must be before order_items!**
   - Right-click `orders` → Import/Export Data
   - File: `olist_orders_dataset.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM orders;` → 99,441

   **Table 6: order_items** (Can only import AFTER orders!)
   - Right-click `order_items` → Import/Export Data
   - File: `olist_order_items_dataset.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM order_items;` → 112,650

   **Table 7: order_reviews**
   - Right-click `order_reviews` → Import/Export Data
   - File: `olist_order_reviews_dataset.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM order_reviews;` → 104,719

   **Table 8: order_payments**
   - Right-click `order_payments` → Import/Export Data
   - File: `olist_order_payments_dataset.csv`
   - OK
   - Verify: `SELECT COUNT(*) FROM order_payments;` → 103,886

   **Table 9: geolocation**
   - Right-click `geolocation` → Import/Export Data
   - File: `olist_geolocation_dataset.csv`
   - OK (may take a few minutes - 1M rows)
   - Verify: `SELECT COUNT(*) FROM geolocation;` → 1,000,163

4. **Final Verification**
   ```sql
   -- Check all tables
   SELECT 'customers' AS table_name, COUNT(*) FROM customers
   UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
   UNION ALL SELECT 'products', COUNT(*) FROM products
   UNION ALL SELECT 'orders', COUNT(*) FROM orders
   UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
   UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews
   UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
   UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
   UNION ALL SELECT 'product_category_translation', COUNT(*) FROM product_category_translation
   ORDER BY table_name;
   ```

5. **Test Queries**
   ```sql
   -- Should return results (no errors)
   SELECT * FROM orders o
   JOIN customers c ON o.customer_id = c.customer_id
   LIMIT 10;

   SELECT * FROM order_items oi
   JOIN products p ON oi.product_id = p.product_id
   LIMIT 10;
   ```

---

## 📋 Quick Reference

| Issue | Use This Solution |
|-------|------------------|
| `\COPY` syntax error | Use GUI Import or change to `COPY` |
| Foreign key error | Import in correct order (parents first) |
| Permission denied | Use GUI Import |
| Path with spaces | Use GUI Import or keep quotes |
| "Table already has data" | `TRUNCATE TABLE table_name CASCADE;` |
| Timestamp errors | `SET datestyle = 'ISO, MDY';` |
| Encoding errors | Add `ENCODING 'UTF8'` |

---

## 🆘 Still Stuck?

### Check These:

1. **Are tables created?**
   ```sql
   SELECT tablename FROM pg_tables WHERE schemaname = 'public';
   ```

2. **Are parent tables populated?**
   ```sql
   SELECT COUNT(*) FROM customers;  -- Need 99,441
   SELECT COUNT(*) FROM orders;     -- Need 99,441
   SELECT COUNT(*) FROM products;   -- Need 32,951
   ```

3. **Any orphaned data?**
   ```sql
   -- Check for orders without customers (should be 0)
   SELECT COUNT(*) FROM orders o
   LEFT JOIN customers c ON o.customer_id = c.customer_id
   WHERE c.customer_id IS NULL;
   ```

4. **Fresh start needed?**
   ```sql
   -- Start completely over
   DROP DATABASE olist_ecommerce;
   CREATE DATABASE olist_ecommerce;
   -- Then re-run create table script
   ```

---

Good luck! 🍀
