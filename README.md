# Sales Analytics: PostgreSQL + Power BI

An end-to-end sales analysis project: a star-schema dataset is loaded into PostgreSQL, explored and analysed with SQL (from data-quality checks to window functions, cohorts and RFM segmentation), and presented in a Power BI report.

## Dataset

A star schema with one fact table and five dimensions (synthetic data, 2018–2024).

| Table | Rows | Description |
|---|---|---|
| `FactSales` | 100,000 | One row per order line: quantity, price, discount, sales, cost, profit, channel, payment method, priority |
| `DimCustomer` | 1,500 | Customer name, signup date, loyalty tier, gender, location |
| `DimProduct` | 200 | Category, subcategory, color, size, standard cost, list price |
| `DimDate` | 2,557 | Calendar 2018-01-01 to 2024-12-31 with year, quarter, month, weekend and holiday flags |
| `DimEmployee` | 50 | Sales employee, role, hire date, location |
| `DimGeography` | 40 | Country, region, city |

```
                 DimDate
                    |
   DimCustomer --- FactSales --- DimProduct
                  /        \
        DimEmployee      DimGeography
```

`FactSales` links to each dimension through its key columns (`OrderDateKey → DimDate.DateKey`, `CustomerKey`, `ProductKey`, `EmployeeKey`, `GeographyKey`).

## Repository structure

```
data/   CSV files for the six tables
sql/
  01_create_schema.sql              creates the tables, keys and indexes
  02_load_data.sql                  loads the CSVs (psql \copy) and checks row counts
  analysis_postgres.sql             data-quality checks (3.x) and exploratory analysis (4.x)
  03_advanced_analysis_postgres.sql advanced analysis with window functions (5.1–5.12)
  basic_to_advance_sql_practice.sql practice queries
powerbi/
  sales-report.pbix                 Power BI report
  screenshots/                      report page screenshots
```

## How to run

1. Install PostgreSQL and create a database: `CREATE DATABASE sales_analysis;`
2. Open psql (or pgAdmin › right-click the database › **PSQL Tool**) connected to `sales_analysis`.
3. Run the schema: `\i 'path/to/sql/01_create_schema.sql'`
4. Edit the file paths in `02_load_data.sql` to point to your `data/` folder, then run: `\i 'path/to/sql/02_load_data.sql'`
5. Check the counts printed at the end (FactSales should be 100,000).
6. Open the analysis files in a query tool and run one query at a time.

## Analysis

**Data quality (3.x):** null checks, duplicate keys, referential integrity, value ranges, ship-before-order checks. Found 137 orders whose ship date (Jan 2025) falls outside the date table, so `ShipDateKey` is kept without a foreign key.

**Exploratory analysis (4.x):** sales trends, category, loyalty tier, geography, discount vs profit, channel × category, top customers and products, loss-making orders, employee performance, shipping delay, signups.

**Advanced analysis (5.x), techniques used:** CTEs, `SUM() OVER ()`, `RANK() OVER (PARTITION BY …)`, `LAG()`, rolling windows (`ROWS BETWEEN 2 PRECEDING AND CURRENT ROW`), cohort analysis with `DATE_TRUNC`, `NTILE()` for RFM and deciles, `CASE` bucketing, `NULLIF` for safe division.

## Key findings

- **Revenue is flat over 7 years.** Month-over-month growth swings about ±15% with no trend; 2018 revenue $10.02M vs 2024 $10.16M.
- **Retention drops right after the first purchase.** The Jan 2018 cohort goes from 856 active customers to 416 a month later, then stabilises around 440–480. The first 30 days are where retention is lost.
- **387 "At risk" customers spend almost as much as Champions** ($52,154 vs $53,618 on average), making them the strongest retention target.
- **Discounts erode margin almost linearly:** 38.0% margin at 0% discount down to 21.9% at 15–20%.
- **Loss-making orders are rare** (1,556 orders, 1.56%, $22,854), concentrated in Kitchen and Clothing.
- **Loyalty tiers don't change customer value:** each tier's profit share matches its customer share almost exactly.
- **Order priority has no effect on shipping time** (about 3.5 days for every priority).
- **Limitation:** the data is very evenly distributed (top 10% of customers bring only 13% of revenue, channel and region margins all within 35.4–35.8%), which suggests it was generated synthetically. Findings describe this dataset, not a real business.

## Power BI report

Two pages built on the same star schema with DAX measures (Revenue, Gross Profit, Profit Margin %, YoY, MoM Growth %, Target Achievement, Top Channel, etc.):

- **Executive Overview:** KPI cards, sales and gross profit by month, revenue by channel and by region.
- **Region details:** drill-through page with top channel, orders, customers, average discount, revenue by channel and by city.

The report file is [`powerbi/sales-report.pbix`](powerbi/sales-report.pbix) (open it with Power BI Desktop).

### Executive Overview
![Executive Overview](powerbi/screenshots/executive-overview.png)

### Region details
![Region details](powerbi/screenshots/region-details.png)

## Tools

PostgreSQL · pgAdmin · SQL · Power BI · DAX
