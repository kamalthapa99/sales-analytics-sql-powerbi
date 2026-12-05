/* ============================================================
   POSTGRES SQL ANALYSIS
   Database: sales_analysis
   Tables: DimCustomer, DimDate, DimEmployee, DimGeography,
           DimProduct, FactSales
   ============================================================ */


/* ============================================================
   STAGE 3 — DATA CLEANING / QUALITY CHECKS
   ============================================================ */

-- 3.1 Null checks across every FK and measure column in the fact table
SELECT
  SUM(CASE WHEN "orderdatekey" IS NULL THEN 1 ELSE 0 END) AS null_orderdate,
  SUM(CASE WHEN "shipdatekey"  IS NULL THEN 1 ELSE 0 END) AS null_shipdate,
  SUM(CASE WHEN "productkey"   IS NULL THEN 1 ELSE 0 END) AS null_product,
  SUM(CASE WHEN "customerkey"  IS NULL THEN 1 ELSE 0 END) AS null_customer,
  SUM(CASE WHEN "employeekey"  IS NULL THEN 1 ELSE 0 END) AS null_employee,
  SUM(CASE WHEN "quantity"     IS NULL THEN 1 ELSE 0 END) AS null_qty,
  SUM(CASE WHEN "salesamount"  IS NULL THEN 1 ELSE 0 END) AS null_sales,
  SUM(CASE WHEN "profit"       IS NULL THEN 1 ELSE 0 END) AS null_profit,
  COUNT(*) AS total_rows
FROM factsales;

-- 3.2 Duplicate primary key check
SELECT COUNT(*) AS total, COUNT(DISTINCT saleskey) AS distinct_keys FROM factsales;
SELECT customerkey, COUNT(*) c FROM dimcustomer GROUP BY customerkey HAVING COUNT(*) > 1;
SELECT productkey,  COUNT(*) c FROM dimproduct  GROUP BY productkey  HAVING COUNT(*) > 1;

-- 3.3 Referential integrity — should all return 0 given Postgres FK constraints,
-- except ShipDateKey which was left unconstrained on purpose (see schema notes)
SELECT COUNT(*) AS orphan_shipdate
FROM factsales f LEFT JOIN dimdate d ON f.shipdatekey = d.datekey
WHERE d.datekey IS NULL;

-- 3.4 Range / sanity checks on measures
SELECT
  MIN(quantity) min_qty, MAX(quantity) max_qty,
  MIN(unitprice) min_price, MAX(unitprice) max_price,
  MIN(discount) min_disc, MAX(discount) max_disc,
  MIN(salesamount) min_sales, MAX(salesamount) max_sales,
  MIN(profit) min_profit, MAX(profit) max_profit
FROM factsales;

-- 3.5 Logical consistency: shipped before ordered?
SELECT COUNT(*) AS ship_before_order FROM factsales WHERE shipdatekey < orderdatekey;

-- 3.6 Negative / non-positive values
SELECT
  SUM(CASE WHEN salesamount <= 0 THEN 1 ELSE 0 END) AS nonpos_sales,
  SUM(CASE WHEN profit < 0 THEN 1 ELSE 0 END)        AS neg_profit,
  SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END)     AS nonpos_qty
FROM factsales;

-- 3.7 Categorical value inventories
SELECT DISTINCT loyaltytier FROM dimcustomer;
SELECT DISTINCT gender FROM dimcustomer;
SELECT DISTINCT category, subcategory FROM dimproduct ORDER BY 1,2;
SELECT DISTINCT channel FROM factsales;
SELECT DISTINCT paymentmethod FROM factsales;
SELECT DISTINCT orderpriority FROM factsales;
SELECT DISTINCT country, region FROM dimgeography ORDER BY 1,2;


/* ============================================================
   STAGE 4 — EDA: UNIVARIATE
   ============================================================ */

-- 4.1 Full numeric summary in one query — Postgres has real STDDEV
-- and PERCENTILE_CONT, no manual workaround needed
SELECT
  COUNT(*) n,
  ROUND(AVG(salesamount),2) mean_sales,
  MIN(salesamount) min_sales,
  MAX(salesamount) max_sales,
  ROUND(STDDEV(salesamount)::numeric,2) stddev_sales,
  ROUND(PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY salesamount)::numeric,2) q1_sales,
  ROUND(PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY salesamount)::numeric,2) median_sales,
  ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY salesamount)::numeric,2) q3_sales
FROM factsales;

-- 4.2 Categorical frequency tables
SELECT loyaltytier, COUNT(*) n, ROUND(100.0*COUNT(*)/(SELECT COUNT(*) FROM dimcustomer),1) pct
FROM dimcustomer GROUP BY loyaltytier ORDER BY n DESC;

SELECT channel, COUNT(*) n, ROUND(100.0*COUNT(*)/(SELECT COUNT(*) FROM factsales),1) pct
FROM factsales GROUP BY channel ORDER BY n DESC;

SELECT category, COUNT(*) n_products FROM dimproduct GROUP BY category ORDER BY n_products DESC;


/* ============================================================
   STAGE 4 — EDA: BIVARIATE
   ============================================================ */

-- 4.3 Sales trend by year/month
SELECT d.year, d.month,
       ROUND(SUM(f.salesamount),2) total_sales,
       ROUND(SUM(f.profit),2) total_profit,
       COUNT(*) n_orders
FROM factsales f
JOIN dimdate d ON f.orderdatekey = d.datekey
GROUP BY d.year, d.month
ORDER BY d.year, d.month;

-- 4.4 Sales by product category
SELECT p.category,
       ROUND(SUM(f.salesamount),2) total_sales,
       ROUND(SUM(f.profit),2) total_profit,
       ROUND(AVG(f.salesamount),2) avg_order_value,
       COUNT(*) n_orders
FROM factsales f
JOIN dimproduct p ON f.productkey = p.productkey
GROUP BY p.category
ORDER BY total_sales DESC;

-- 4.5 Sales by loyalty tier
SELECT c.loyaltytier,
       ROUND(SUM(f.salesamount),2) total_sales,
       ROUND(AVG(f.salesamount),2) avg_order_value,
       COUNT(DISTINCT f.customerkey) n_customers
FROM factsales f
JOIN dimcustomer c ON f.customerkey = c.customerkey
GROUP BY c.loyaltytier
ORDER BY total_sales DESC;

-- 4.6 Sales by geography
SELECT g.country, g.region,
       ROUND(SUM(f.salesamount),2) total_sales,
       COUNT(*) n_orders
FROM factsales f
JOIN dimgeography g ON f.geographykey = g.geographykey
GROUP BY g.country, g.region
ORDER BY total_sales DESC;

-- 4.7 Discount vs Profit relationship
SELECT
  ROUND(discount,2) AS discount_level,
  COUNT(*) n_orders,
  ROUND(AVG(profit),2) avg_profit,
  ROUND(AVG(salesamount),2) avg_sales
FROM factsales
GROUP BY ROUND(discount,2)
ORDER BY discount_level;

-- 4.8 Channel x Category crosstab
SELECT f.channel, p.category, COUNT(*) n_orders, ROUND(SUM(f.salesamount),2) total_sales
FROM factsales f JOIN dimproduct p ON f.productkey = p.productkey
GROUP BY f.channel, p.category
ORDER BY f.channel, total_sales DESC;


/* ============================================================
   STAGE 4 — EDA: MULTIVARIATE / BUSINESS QUESTIONS
   ============================================================ */

-- 4.9 Top 10 customers by lifetime spend
SELECT c.customerkey, c.customername, c.loyaltytier,
       ROUND(SUM(f.salesamount),2) lifetime_spend,
       COUNT(*) n_orders
FROM factsales f JOIN dimcustomer c ON f.customerkey = c.customerkey
GROUP BY c.customerkey, c.customername, c.loyaltytier
ORDER BY lifetime_spend DESC
LIMIT 10;

-- 4.10 Top 10 products by profit
SELECT p.productname, p.category,
       ROUND(SUM(f.profit),2) total_profit,
       ROUND(SUM(f.salesamount),2) total_sales,
       SUM(f.quantity) units_sold
FROM factsales f JOIN dimproduct p ON f.productkey = p.productkey
GROUP BY p.productname, p.category
ORDER BY total_profit DESC
LIMIT 10;

-- 4.11 Loss-making orders (negative profit)
SELECT p.category, f.channel, COUNT(*) n_loss_orders, ROUND(SUM(f.profit),2) total_loss
FROM factsales f JOIN dimproduct p ON f.productkey = p.productkey
WHERE f.profit < 0
GROUP BY p.category, f.channel
ORDER BY total_loss ASC;

-- 4.12 Employee performance
SELECT e.employeename, e.role,
       ROUND(SUM(f.salesamount),2) total_sales,
       COUNT(*) n_orders
FROM factsales f JOIN dimemployee e ON f.employeekey = e.employeekey
GROUP BY e.employeename, e.role
ORDER BY total_sales DESC
LIMIT 15;

-- 4.13 Average shipping delay (days) by channel — Postgres date math is
-- direct once both dates are converted from integer YYYYMMDD to DATE
SELECT f.channel,
       ROUND(AVG(
         TO_DATE(f.shipdatekey::text, 'YYYYMMDD')
         - TO_DATE(f.orderdatekey::text, 'YYYYMMDD')
       ),2) AS avg_ship_days
FROM factsales f
GROUP BY f.channel;

-- 4.14 New customer signups by year
SELECT EXTRACT(YEAR FROM signupdate) AS signup_year, COUNT(*) AS new_customers
FROM dimcustomer
GROUP BY signup_year
ORDER BY signup_year;

-- 4.15 RFM base query (Recency, Frequency, Monetary) for segmentation
SELECT
  c.customerkey,
  c.customername,
  MAX(d.date) AS last_order_date,
  COUNT(*) AS frequency,
  ROUND(SUM(f.salesamount),2) AS monetary
FROM factsales f
JOIN dimcustomer c ON f.customerkey = c.customerkey
JOIN dimdate d ON f.orderdatekey = d.datekey
GROUP BY c.customerkey, c.customername
ORDER BY monetary DESC;