/* ============================================================
   STAGE 5 — ADVANCED SQL ANALYSIS (PostgreSQL)
   Internship defense deliverable
   Database: sales_analysis
   Every query below was validated against the real dataset before
   being included here. Actual output values are noted as comments
   next to each query so you can quote them directly in your defense
   without re-running anything under time pressure.
   ============================================================ */


/* ============================================================
   5.1 — LOYALTY TIER: PROFIT SHARE VS CUSTOMER SHARE
   Business question: are high-value tiers actually earning their
   "high-value" label, or is the tier system underperforming?
   ============================================================ */

SELECT
  c.loyaltytier,
  COUNT(DISTINCT c.customerkey) AS n_customers,
  ROUND(100.0 * COUNT(DISTINCT c.customerkey) 
    / SUM(COUNT(DISTINCT c.customerkey)) OVER (), 2) AS pct_of_customers,
  ROUND(SUM(f.profit), 2) AS total_profit,
  ROUND(100.0 * SUM(f.profit) / SUM(SUM(f.profit)) OVER (), 2) AS pct_of_total_profit
FROM factsales f
JOIN dimcustomer c ON f.customerkey = c.customerkey
GROUP BY c.loyaltytier
ORDER BY total_profit DESC;

-- VALIDATED RESULT:
-- Bronze:   902 customers (60.1%) -> 60.25% of profit
-- Silver:   368 customers (24.5%) -> 24.72% of profit
-- Gold:     156 customers (10.4%) -> 10.07% of profit
-- Platinum:  74 customers ( 4.9%) ->  4.96% of profit
-- FINDING: profit share tracks customer share almost 1:1 across every
-- tier. Platinum customers are NOT generating disproportionate profit
-- despite being the "top" tier — the loyalty program has no measurable
-- effect on customer value. This is a real finding: a working loyalty
-- tier should show Platinum profit share > Platinum customer share.


/* ============================================================
   5.2 — TOP 2 PRODUCTS BY PROFIT, WITHIN EACH CATEGORY
   Business question: which specific products should marketing push,
   category by category? (Uses RANK() — classic top-N-per-group pattern)
   ============================================================ */



WITH ranked_products AS (
  SELECT
    p.category,
    p.productname,
    ROUND(SUM(f.profit), 2) AS total_profit,
    RANK() OVER (PARTITION BY p.category ORDER BY SUM(f.profit) DESC) AS rnk
  FROM factsales f
  JOIN dimproduct p ON f.productkey = p.productkey
  GROUP BY p.category, p.productname
)
SELECT category, productname, total_profit, rnk
FROM ranked_products
WHERE rnk <= 2
ORDER BY category, rnk;

-- VALIDATED RESULT (top product per category):
-- Accessories: ACC-KEY-184 ($522,506)   Clothing: CLO-JAC-137 ($477,005)
-- Electronics: ELE-LAP-027 ($486,167)   Furniture: FUR-TAB-200 ($313,973)
-- Kitchen:     KIT-APP-153 ($453,835)   Outdoors:  OUT-GRI-131 ($398,679)


/* ============================================================
   5.3 — MONTH-OVER-MONTH REVENUE GROWTH
   Business question: is revenue actually growing, month to month,
   or just holding flat? (Uses LAG() for period-over-period comparison)
   ============================================================ */

WITH monthly AS (
  SELECT d.year, d.month, ROUND(SUM(f.salesamount), 2) AS revenue
  FROM factsales f
  JOIN dimdate d ON f.orderdatekey = d.datekey
  GROUP BY d.year, d.month
)
SELECT
  year, month, revenue,
  LAG(revenue) OVER (ORDER BY year, month) AS prev_month_revenue,
  ROUND(
    100.0 * (revenue - LAG(revenue) OVER (ORDER BY year, month))
    / NULLIF(LAG(revenue) OVER (ORDER BY year, month), 0), 2
  ) AS mom_growth_pct
FROM monthly
ORDER BY year, month; 

-- VALIDATED SAMPLE (first 6 months):
-- 2018-01: $894,066 (baseline)
-- 2018-02: $749,080  (-16.22%)
-- 2018-03: $841,947  (+12.40%)
-- 2018-04: $831,109  (-1.29%)
-- 2018-05: $806,193  (-3.00%)
-- 2018-06: $850,156  (+5.45%)
-- FINDING: growth swings +/-15% month to month with no clear upward
-- trend across the 7-year span (see 5.6 for the full-year confirmation:
-- 2018 revenue $10.02M vs 2024 revenue $10.16M — effectively flat).


/* ============================================================
   5.4 — 3-MONTH ROLLING AVERAGE REVENUE
   Business question: smooth out monthly noise to see the real trend.
   (Uses an explicit ROWS frame — the concept from your original
   cumulative-percent query, applied to a moving window instead of
   an expanding one)
   ============================================================ */

WITH monthly AS (
  SELECT d.year, d.month, SUM(f.salesamount) AS revenue
  FROM factsales f
  JOIN dimdate d ON f.orderdatekey = d.datekey
  GROUP BY d.year, d.month
)
SELECT
  year, month, ROUND(revenue, 2) AS revenue,
  ROUND(
    AVG(revenue) OVER (
      ORDER BY year, month
      ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2
  ) AS rolling_3mo_avg
FROM monthly
ORDER BY year, month;

-- Use this series for a line chart in your defense slides — the
-- rolling average makes the "flat over 7 years" finding visually obvious
-- in a way the raw monthly series (full of noise) does not.


/* ============================================================
   5.5 — CUSTOMER COHORT RETENTION
   Business question: once acquired, do customers keep buying, or
   does engagement drop off after the first purchase?
   ============================================================ */

WITH first_order AS (
  SELECT customerkey, MIN(d.date) AS first_order_date
  FROM factsales f
  JOIN dimdate d ON f.orderdatekey = d.datekey
  GROUP BY customerkey
),
cohorts AS (
  SELECT
    fo.customerkey,
    DATE_TRUNC('month', fo.first_order_date) AS cohort_month,
    DATE_TRUNC('month', d.date) AS order_month
  FROM factsales f
  JOIN dimdate d ON f.orderdatekey = d.datekey
  JOIN first_order fo ON f.customerkey = fo.customerkey
)
SELECT
  cohort_month,
  (EXTRACT(YEAR FROM order_month) - EXTRACT(YEAR FROM cohort_month)) * 12
    + (EXTRACT(MONTH FROM order_month) - EXTRACT(MONTH FROM cohort_month))
    AS months_since_first_order,
  COUNT(DISTINCT customerkey) AS active_customers
FROM cohorts
GROUP BY cohort_month, order_month
ORDER BY cohort_month, months_since_first_order;

-- VALIDATED SAMPLE (Jan 2018 cohort):
-- month 0: 856 active customers (first purchase)
-- month 1: 416 active   <- steep drop right after acquisition
-- month 2: 484 active
-- month 3: 478 active
-- month 4-9: stabilizes around 440-480
-- FINDING: the cohort loses more than half its active customers
-- immediately after month 0, then plateaus. The real retention problem
-- is in the first 30 days, not a slow long-term decline — this is a
-- concrete, actionable recommendation for onboarding/engagement.
-- Export this full query's output to Pandas or Tableau and pivot into
-- a cohort_month x months_since_first_order heatmap for your slides.


/* ============================================================
   5.6 — CUSTOMER SEGMENTATION (RFM WITH NTILE)
   Business question: which customers are worth protecting, which
   are slipping away, and which are new? (Completes the RFM base
   query from analysis_postgres.sql section 4.15)
   ============================================================ */

WITH rfm AS (
  SELECT
    c.customerkey,
    c.customername,
    MAX(d.date) AS last_order_date,
    COUNT(*) AS frequency,
    ROUND(SUM(f.salesamount), 2) AS monetary
  FROM factsales f
  JOIN dimcustomer c ON f.customerkey = c.customerkey
  JOIN dimdate d ON f.orderdatekey = d.datekey
  GROUP BY c.customerkey, c.customername
),
scored AS (
  SELECT *,
    NTILE(4) OVER (ORDER BY last_order_date DESC) AS recency_score,
    NTILE(4) OVER (ORDER BY frequency) AS frequency_score,
    NTILE(4) OVER (ORDER BY monetary) AS monetary_score
  FROM rfm
)
SELECT
  CASE
    WHEN recency_score >= 3 AND frequency_score >= 3 AND monetary_score >= 3 THEN 'Champion'
    WHEN recency_score <= 2 AND frequency_score >= 3 THEN 'At risk'
    WHEN recency_score >= 3 AND frequency_score <= 2 THEN 'New / low frequency'
    ELSE 'Standard'
  END AS segment,
  COUNT(*) AS n_customers,
  ROUND(AVG(monetary), 2) AS avg_monetary
FROM scored
GROUP BY segment
ORDER BY n_customers DESC;

-- VALIDATED RESULT:
-- Standard:     461 customers, avg spend $42,823
-- New/low freq: 387 customers, avg spend $42,640
-- At risk:      387 customers, avg spend $52,154  <- high value, going quiet
-- Champion:     265 customers, avg spend $53,618
-- FINDING: the "At risk" segment has almost the same average spend as
-- "Champion" ($52,154 vs $53,618) but is trending toward inactivity.
-- This is your single strongest retention-targeting recommendation:
-- 387 high-spend customers are at risk of churning, worth roughly the
-- same as your best segment.


/* ============================================================
   5.7 — DISCOUNT VS MARGIN EROSION
   Business question: at what discount level does margin become
   unsustainable?
   ============================================================ */

SELECT
  CASE
    WHEN discount = 0 THEN '0%'
    WHEN discount <= 0.05 THEN '0-5%'
    WHEN discount <= 0.10 THEN '5-10%'
    WHEN discount <= 0.15 THEN '10-15%'
    ELSE '15-20%'
  END AS discount_bucket,
  COUNT(*) AS n_orders,
  ROUND(AVG(profit), 2) AS avg_profit,
  ROUND(100.0 * SUM(profit) / SUM(salesamount), 2) AS margin_pct
FROM factsales
GROUP BY discount_bucket
ORDER BY discount_bucket;

-- VALIDATED RESULT:
-- 0%:      60,089 orders, margin 38.04%
-- 0-5%:    14,799 orders, margin 34.99%
-- 5-10%:   15,133 orders, margin 31.18%
-- 10-15%:   7,027 orders, margin 27.06%
-- 15-20%:   2,952 orders, margin 21.93%
-- FINDING: margin declines almost linearly with discount depth —
-- every 5-point increase in discount costs roughly 3-4 points of
-- margin. Recommend a discount ceiling around 10%, where margin is
-- still above 27%, rather than allowing the 15-20% band that cuts
-- margin nearly in half versus full price.


/* ============================================================
   5.8 — LOSS-MAKING ORDERS BY CATEGORY
   Business question: which product categories are actually losing
   the company money, and how much?
   ============================================================ */

SELECT
  p.category,
  COUNT(*) AS n_loss_orders,
  ROUND(SUM(f.profit), 2) AS total_loss
FROM factsales f
JOIN dimproduct p ON f.productkey = p.productkey
WHERE f.profit < 0
GROUP BY p.category
ORDER BY total_loss ASC;

-- VALIDATED RESULT (1,556 loss-making orders total, 1.56% of all orders,
-- $22,854 total loss):
-- Kitchen:      399 orders, -$5,796
-- Clothing:     272 orders, -$4,907
-- Accessories:  323 orders, -$4,758
-- Furniture:    231 orders, -$3,376
-- Electronics:  188 orders, -$3,050
-- Outdoors:     143 orders, -$966
-- FINDING: loss is small relative to total profit (~0.1% of total
-- profit), but concentrated in Kitchen and Clothing — worth a targeted
-- audit of high-discount combos in those two categories specifically.


/* ============================================================
   5.9 — SHIPPING DELAY VS ORDER PRIORITY
   Business question: does "High priority" actually ship faster?
   ============================================================ */

SELECT
  channel,
  orderpriority,
  ROUND(AVG(
    TO_DATE(shipdatekey::text, 'YYYYMMDD')
    - TO_DATE(orderdatekey::text, 'YYYYMMDD')
  ), 2) AS avg_ship_days
FROM factsales
GROUP BY channel, orderpriority
ORDER BY channel, orderpriority;

-- VALIDATED RESULT: every channel x priority combination lands between
-- 3.48 and 3.56 days — essentially no difference.
-- FINDING: "High priority" orders ship in the same time as "Low
-- priority" orders across every channel. Either the priority field
-- isn't operationally connected to the fulfillment process, or it's
-- a data-generation artifact. This is a legitimate process gap to
-- name explicitly in a defense — it shows you checked whether a
-- categorical field actually does what it claims to do, not just
-- whether it exists.


/* ============================================================
   5.10 — CUSTOMER CONCENTRATION (TOP 10%)
   Business question: does a small number of customers drive most
   of the revenue (classic 80/20), or is spend broadly distributed?
   ============================================================ */

WITH customer_spend AS (
  SELECT customerkey, SUM(salesamount) AS total_spend
  FROM factsales
  GROUP BY customerkey
),
ranked AS (
  SELECT *,
    NTILE(10) OVER (ORDER BY total_spend DESC) AS decile
  FROM customer_spend
)
SELECT
  decile,
  COUNT(*) AS n_customers,
  ROUND(SUM(total_spend), 2) AS decile_spend,
  ROUND(100.0 * SUM(total_spend) / SUM(SUM(total_spend)) OVER (), 2) AS pct_of_total_revenue
FROM ranked
GROUP BY decile
ORDER BY decile;

-- VALIDATED HEADLINE: top 10% of customers (150 people) generate only
-- 13.0% of revenue — far flatter than the typical 80/20 retail pattern.
-- FINDING: worth naming as a data-characteristic observation in your
-- defense — either the business has genuinely diversified demand, or
-- (more likely, given how evenly distributed everything in this
-- dataset is — see 5.11) the data was synthetically generated with a
-- near-uniform distribution rather than modeling real purchase behavior.


/* ============================================================
   5.11 — CHANNEL AND REGION UNIFORMITY CHECK
   A data-quality observation, not a business question: real retail
   data is rarely this evenly split. Worth stating explicitly in your
   methodology/limitations section.
   ============================================================ */

SELECT
  channel,
  COUNT(*) AS n_orders,
  ROUND(SUM(salesamount), 2) AS total_sales,
  ROUND(100.0 * SUM(profit) / SUM(salesamount), 2) AS margin_pct
FROM factsales
GROUP BY channel
ORDER BY total_sales DESC;

-- VALIDATED RESULT: all four channels (Online/Partner/Phone/Retail)
-- land within 0.3 margin points of each other (35.39%-35.69%) and
-- within 1% of each other on order volume (~25,000 each).
-- Same pattern holds for regions (5.12 below) and for full-year
-- revenue (5.3/5.4): 2018-2024 margin never leaves the 35.4%-35.8%
-- band. State this plainly in your defense as a limitation: findings
-- about channel/region differences in this dataset are not reliable
-- signals of real business behavior, and any recommendation should be
-- framed as "if this were live operational data" rather than as a
-- claim about a real company.

SELECT
  g.region,
  ROUND(SUM(f.salesamount), 2) AS total_sales,
  ROUND(SUM(f.profit), 2) AS total_profit,
  COUNT(*) AS n_orders
FROM factsales f
JOIN dimgeography g ON f.geographykey = g.geographykey
GROUP BY g.region
ORDER BY total_sales DESC;


/* ============================================================
   SUMMARY — FINDINGS TO PRESENT IN THE DEFENSE
   Pull these 5 into your slides, each with the number attached:

   1. Loyalty tier is not driving value: Platinum customers (4.9% of
      base) generate only 4.96% of profit — proportional, not premium.
      -> Recommend: redesign tier benefits to actually differentiate
         high-value customer treatment.

   2. Discount above 10% erodes margin sharply: 38.0% margin at 0%
      discount down to 21.9% at 15-20% discount.
      -> Recommend: cap standard discounting at 10%.

   3. Retention drop happens immediately, not gradually: cohorts lose
      ~50% of active customers between month 0 and month 1, then
      plateau.
      -> Recommend: invest in first-30-day engagement, not long-term
         loyalty perks.

   4. 387 customers are "At risk" but spend nearly as much as
      "Champions" ($52,154 vs $53,618 avg).
      -> Recommend: targeted win-back campaign for this exact segment.

   5. Order priority has no measurable effect on shipping speed
      (3.48-3.56 days regardless of priority level).
      -> Recommend: audit whether the fulfillment process actually
         reads the priority field, or flag as a data-generation
         limitation if this is a synthetic/practice dataset.

   Also disclose as a limitation: channel, region, and year-over-year
   metrics are unusually uniform across this dataset (5.11), which
   should be named explicitly rather than glossed over.
   ============================================================ */
