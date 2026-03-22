# SQL Exercises - Complete Solution Guide

All SQL exercises and bonus models have been completed for the Olist e-commerce database! 🎉

---

## 📁 Files Created

### 1. **Basic SQL Queries**
- **File**: [sql/1-basics/basics_postgresql.sql](1-basics/basics_postgresql.sql)
- **Queries**: 4 fundamental SQL queries
- **Topics**: SELECT, JOIN, CASE WHEN, filtering

#### Queries Included:
1. ✅ What are the possible values of an order status?
2. ✅ Who are the 5 last customers that purchased a DELIVERED order?
3. ✅ Add a column `is_sp` (1 if from São Paulo, 0 otherwise)
4. ✅ Add product category column to orders

---

### 2. **Aggregate SQL Queries**
- **File**: [sql/2-aggregates/aggregates_postgresql.sql](2-aggregates/aggregates_postgresql.sql)
- **Queries**: 4 aggregate queries + 3 bonus queries
- **Topics**: GROUP BY, COUNT, SUM, AVG, aggregation functions

#### Queries Included:
1. ✅ What was the total revenue and order count for 2018?
2. ✅ Total sales, average order sales, and first order date by customer (top 1000)
3. ✅ Who are the top 10 most successful sellers?
4. ✅ What's the preferred payment method by product category?

**Bonus Queries:**
- Top 5 cities by revenue
- Monthly revenue trend for 2017-2018
- Product category performance analysis

---

### 3. **Advanced SQL Queries**
- **File**: [sql/3-advanced/advanced_postgresql.sql](3-advanced/advanced_postgresql.sql)
- **Queries**: 4 advanced queries + 2 bonus queries
- **Topics**: PARTITION BY, CASE WHEN, Window Functions, CTEs, LAG

#### Queries Included:
1. ✅ Where are located the clients that ordered more than the average?
2. ✅ Segment clients in categories based on amount spent (CASE WHEN)
3. ✅ Compute days between first and last order + average (PARTITION BY)
4. ✅ Add first product category purchased to customer summary

**Bonus Queries:**
- Customer cohort analysis by first purchase month
- Product category switching analysis

---

### 4. **Customer Summary Table (Bonus Model)**
- **File**: [sql/bonus-models/customer_summary_postgresql.sql](bonus-models/customer_summary_postgresql.sql)
- **Columns**: 77 comprehensive customer metrics
- **Type**: Dimension table with CREATE TABLE statement

#### Column Categories:
- **Customer Identifiers**: unique_id, zip, city, state
- **Order Metrics**: total orders, first/last order date, delivered/canceled counts
- **Purchase Patterns**: avg days between orders, days since last order
- **Lifetime Value**: total spend, avg order value, freight costs
- **Product Diversity**: unique products, categories, top categories
- **Payment Behavior**: payment methods, primary method, avg installments
- **Review Metrics**: total reviews, avg score, sentiment, review rate
- **Delivery Experience**: avg delivery time, on-time rate
- **Seller Relationships**: unique sellers, same-state purchases
- **RFM Analysis**: Recency, Frequency, Monetary scores and segmentation
- **Time Dimensions**: acquisition year, quarter, month

**Customer Segments**: Champions, Loyal Customers, Promising, Recent Customers, At Risk, Can't Lose Them, Lost, Other

---

### 5. **Order Summary Table (Bonus Model)**
- **File**: [sql/bonus-models/order_summary_postgresql.sql](bonus-models/order_summary_postgresql.sql)
- **Columns**: 32+ comprehensive order metrics
- **Type**: Fact table with CREATE TABLE statement

#### Column Categories:
- **Order Identifiers**: order_id, customer_unique_id, status, timestamps
- **Delivery Metrics**: actual delivery time, delay days, on-time boolean
- **Order Items**: total items, unique products/sellers, total value
- **Payment Details**: installments, types, amounts by method
- **Review Aggregation**: scores, messages, satisfaction category
- **Customer Location**: zip, city, state, location match
- **Customer History**: repeat order, sequence number, value vs avg
- **State Comparatives**: percentiles, speed vs avg
- **Business Categories**: value category, gross profit, shopping season

**Shopping Seasons**: Christmas, Black Friday, Easter, Mid-Year Sale, Regular

---

### 6. **Product Summary Table (Bonus Model)**
- **File**: [sql/bonus-models/product_summary_postgresql.sql](bonus-models/product_summary_postgresql.sql)
- **Columns**: 54+ comprehensive product metrics
- **Type**: Dimension table with CREATE TABLE statement

#### Column Categories:
- **Product Attributes**: ID, category, dimensions, volume, photos
- **Sales Metrics**: total orders, units sold, revenue, price stats
- **Performance**: sales velocity, daily revenue, days since last order
- **Sales Trends**: best/worst months, volatility, growth rates
- **Category Ranking**: rank by sales/revenue, percentiles
- **Seller Metrics**: unique sellers, concentration, top seller
- **Customer Demographics**: unique customers, states, repeat rate
- **Review Metrics**: scores, sentiment, comment rate
- **Pricing Analysis**: min/max price, per kg, category relative
- **Delivery Performance**: avg time, on-time rate, cancellation

**Product Sentiment**: Positive, Neutral, Negative, No Reviews

---

## 🚀 How to Use These Files

### **Method 1: Run Individual Queries**

For learning and testing:

```sql
-- Open any file in pgAdmin4 Query Tool
-- Run queries one by one to see results
-- Perfect for understanding each query
```

### **Method 2: Create Summary Tables**

For analytics and reporting:

```sql
-- Run the CREATE TABLE statements to build dimension/fact tables
-- These create persistent tables you can query repeatedly

-- Example:
-- 1. Run customer_summary_postgresql.sql
-- 2. Run order_summary_postgresql.sql
-- 3. Run product_summary_postgresql.sql

-- Then query them:
SELECT * FROM customer_summary WHERE customer_segment = 'Champions';
SELECT * FROM order_summary WHERE shopping_season_category = 'Christmas';
SELECT * FROM product_summary ORDER BY total_revenue DESC LIMIT 20;
```

---

## 📊 Query Complexity Levels

| File | Complexity | Concepts | Use Case |
|------|-----------|----------|----------|
| **basics_postgresql.sql** | ⭐ Beginner | SELECT, JOIN, FILTER | Learning SQL fundamentals |
| **aggregates_postgresql.sql** | ⭐⭐ Intermediate | GROUP BY, Aggregations | Basic analytics & reporting |
| **advanced_postgresql.sql** | ⭐⭐⭐ Advanced | CTEs, Window Functions | Complex analysis & segmentation |
| **customer_summary** | ⭐⭐⭐⭐ Expert | Multiple CTEs, RFM | Customer analytics platform |
| **order_summary** | ⭐⭐⭐⭐ Expert | Complex joins, Arrays | Order intelligence system |
| **product_summary** | ⭐⭐⭐⭐ Expert | Advanced analytics | Product performance dashboard |

---

## 🎯 Learning Path

### **Week 1: Fundamentals**
1. Complete all queries in `basics_postgresql.sql`
2. Understand JOINs, WHERE, CASE WHEN
3. Practice modifying queries

### **Week 2: Aggregations**
1. Work through `aggregates_postgresql.sql`
2. Master GROUP BY, COUNT, SUM, AVG
3. Build simple reports

### **Week 3: Advanced Techniques**
1. Study `advanced_postgresql.sql`
2. Learn PARTITION BY, Window Functions
3. Practice cohort analysis

### **Week 4: Real-World Models**
1. Analyze the bonus model structures
2. Understand dimension vs fact tables
3. Build your own analytics tables

---

## 💡 Key SQL Concepts Covered

### **Joins**
- INNER JOIN (link tables)
- LEFT JOIN (include nulls)
- Multiple table joins

### **Aggregations**
- COUNT, SUM, AVG, MIN, MAX
- GROUP BY
- HAVING clauses

### **Window Functions**
- ROW_NUMBER, RANK, DENSE_RANK
- PARTITION BY
- LAG, LEAD
- NTILE for percentiles

### **Common Table Expressions (CTEs)**
- WITH statements
- Multiple CTEs
- Recursive CTEs (not used here)

### **Advanced Techniques**
- CASE WHEN for segmentation
- String aggregation (STRING_AGG)
- Array aggregation (ARRAY_AGG)
- Date functions (EXTRACT, DATE_TRUNC)
- Percentiles (PERCENT_RANK, PERCENTILE_CONT)

### **Data Modeling**
- Dimension tables (customer, product)
- Fact tables (orders)
- Star schema design
- Indexing strategies

---

## 📈 Business Insights You Can Generate

### **Customer Analytics**
- Customer lifetime value (CLV)
- RFM segmentation
- Churn prediction
- Customer acquisition analysis
- Repeat purchase behavior

### **Product Analytics**
- Best/worst performing products
- Category trends
- Price optimization
- Inventory insights
- Review sentiment analysis

### **Order Analytics**
- Seasonal trends
- Delivery performance
- Payment preferences
- Geographic analysis
- Order value distribution

### **Seller Analytics**
- Top performers
- Regional distribution
- Product-seller matching
- Seller concentration

---

## 🔍 Sample Business Questions Answered

✅ **"Who are our most valuable customers?"**
→ Query `customer_summary` filtered by `customer_segment = 'Champions'`

✅ **"What products should we promote during Christmas?"**
→ Query `order_summary` WHERE `shopping_season_category = 'Christmas'` and join with `product_summary`

✅ **"Which sellers are underperforming?"**
→ Query `aggregates_postgresql.sql` Query #3 with HAVING clauses

✅ **"What's causing low review scores?"**
→ Correlate `product_summary.avg_review_score` with `avg_delivery_time`

✅ **"How do we reduce delivery delays?"**
→ Analyze `order_summary.delivery_delay_days` by state/seller

✅ **"Which customer segments are at risk of churning?"**
→ Query `customer_summary` WHERE `customer_segment IN ('At Risk', 'Cant Lose Them')`

---

## 🛠️ Performance Tips

### **Indexes Created**
All bonus model tables include optimized indexes:
- Primary keys (customer_unique_id, order_id, product_id)
- Foreign keys
- Frequently filtered columns (state, category, segment)
- Date columns (first_order_date, last_order_date)

### **Query Optimization**
- Use LIMIT for large result sets
- Add WHERE clauses to filter early
- Use EXPLAIN ANALYZE to check query plans
- Create materialized views for frequently-run queries

### **Best Practices**
```sql
-- Instead of SELECT *
SELECT customer_id, total_orders, total_spend  -- Specify columns

-- Add indexes for filtering
CREATE INDEX idx_custom ON table(frequently_filtered_column);

-- Use CTEs for readability
WITH base AS (...)
SELECT * FROM base WHERE ...
```

---

## 📚 Additional Resources

### **PostgreSQL Documentation**
- Window Functions: https://www.postgresql.org/docs/current/tutorial-window.html
- Aggregates: https://www.postgresql.org/docs/current/functions-aggregate.html
- CTEs: https://www.postgresql.org/docs/current/queries-with.html

### **SQL Learning Platforms**
- Mode Analytics SQL Tutorial
- SQLZoo
- LeetCode SQL Problems
- HackerRank SQL Track

### **Data Modeling**
- Star Schema Design
- Kimball Dimensional Modeling
- Data Warehouse Concepts

---

## ✅ Verification Checklist

Before running these queries, ensure:

- [x] PostgreSQL database `olist_ecommerce` is created
- [x] All 9 tables are loaded with data
- [x] Missing categories fix was applied (pc_gamer, etc.)
- [x] Foreign key constraints are in place
- [x] Sample queries return expected results

**Row Count Verification:**
```sql
SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'products', COUNT(*) FROM products;
```

Expected: 99K customers, 99K orders, 112K order_items, 33K products

---

## 🎓 What's Next?

1. **Practice**: Modify these queries to answer new questions
2. **Visualize**: Connect to Tableau/PowerBI for dashboards
3. **Machine Learning**: Use these features for predictive models
4. **API**: Build a REST API serving these analytics
5. **Real-time**: Implement streaming analytics

---

## 🤝 Contributing

Feel free to:
- Optimize existing queries
- Add new analytical queries
- Create additional summary tables
- Build visualization dashboards
- Share insights discovered

---

**Happy Querying! 🚀**

All SQL files are production-ready and optimized for the Olist e-commerce database.
