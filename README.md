<div align="center">

# 📊 Sales Analytics: PostgreSQL & Power BI

**End-to-end analysis of 100,000 sales orders (2018–2024), from a star-schema database to advanced SQL insights and an interactive Power BI dashboard.**

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-336791?logo=postgresql&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-Advanced-blue)
![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811?logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-Measures-orange)
![Status](https://img.shields.io/badge/status-complete-success)

</div>

<p align="center">
  <img src="powerbi/screenshots/executive-overview.png" alt="Executive Overview dashboard" width="850">
</p>

---

## 📑 Table of Contents

1. [Project Overview](#-project-overview)
2. [Business Questions](#-business-questions)
3. [Data Model](#-data-model)
4. [Tech Stack](#-tech-stack)
5. [Project Workflow](#-project-workflow)
6. [Key Insights](#-key-insights)
7. [Recommendations](#-recommendations)
8. [Power BI Dashboard](#-power-bi-dashboard)
9. [SQL Techniques](#-sql-techniques)
10. [Repository Structure](#-repository-structure)
11. [How to Run](#-how-to-run)
12. [Limitations](#-limitations)

---

## 🎯 Project Overview

This project analyses the sales activity of a multi-channel retailer selling through **Online, Retail, Partner and Phone** channels across **5 regions**. The goal is to turn raw transactional data into clear answers about revenue trends, profitability, customer behaviour and operations, and to present them in a dashboard decision-makers can use.

| | |
|---|---|
| **Orders** | 100,000 |
| **Period** | Jan 2018 – Dec 2024 (84 months) |
| **Customers** | 1,500 |
| **Products** | 200 across 6 categories |
| **Total revenue** | $70.6M · Profit $25.1M · Margin 35.6% |

## ❓ Business Questions

1. Is revenue growing over time, month by month and year by year?
2. Which channels, regions, categories and products drive revenue and profit?
3. Do loyalty tiers reflect real differences in customer value?
4. How well are new customers retained after their first purchase?
5. Which customer segments are most valuable, and which are at risk?
6. How much do discounts erode margin, and where do loss-making orders come from?
7. Does order priority actually speed up shipping?

## 🗂 Data Model

A **star schema**: one fact table of order lines surrounded by five dimension tables.

```mermaid
erDiagram
    FactSales }o--|| DimDate : "OrderDateKey"
    FactSales }o--|| DimCustomer : "CustomerKey"
    FactSales }o--|| DimProduct : "ProductKey"
    FactSales }o--|| DimEmployee : "EmployeeKey"
    FactSales }o--|| DimGeography : "GeographyKey"
    DimCustomer }o--|| DimGeography : "GeographyKey"
    DimEmployee }o--|| DimGeography : "GeographyKey"

    FactSales {
        int SalesKey PK
        int OrderDateKey FK
        int ShipDateKey
        int ProductKey FK
        int CustomerKey FK
        int EmployeeKey FK
        int GeographyKey FK
        int Quantity
        numeric UnitPrice
        numeric Discount
        numeric SalesAmount
        numeric TotalCost
        numeric Profit
        text Channel
        text PaymentMethod
        text OrderPriority
    }
    DimCustomer {
        int CustomerKey PK
        text CustomerName
        date SignupDate
        text LoyaltyTier
        text Gender
    }
    DimProduct {
        int ProductKey PK
        text ProductName
        text Category
        text SubCategory
        numeric StandardCost
        numeric ListPrice
    }
    DimDate {
        int DateKey PK
        date Date
        int Year
        int Quarter
        int Month
        bool IsWeekend
        bool IsHoliday
    }
    DimEmployee {
        int EmployeeKey PK
        text EmployeeName
        text Role
        date HireDate
    }
    DimGeography {
        int GeographyKey PK
        text Country
        text Region
        text City
    }
```

| Table | Rows | Grain |
|---|---:|---|
| `FactSales` | 100,000 | One order line |
| `DimCustomer` | 1,500 | One customer |
| `DimProduct` | 200 | One product |
| `DimDate` | 2,557 | One calendar day |
| `DimEmployee` | 50 | One sales employee |
| `DimGeography` | 40 | One city |

## 🛠 Tech Stack

| Tool | Used for |
|---|---|
| **PostgreSQL** | Data storage, schema with primary and foreign keys, indexes |
| **pgAdmin / psql** | Loading data and running queries |
| **SQL** | Data-quality checks, exploratory and advanced analysis |
| **Power BI** | Data model, interactive dashboard |
| **DAX** | KPIs and time-intelligence measures (YoY, MoM, prior year) |

## 🔄 Project Workflow

```mermaid
flowchart LR
    A[CSV files] --> B[PostgreSQL<br/>star schema]
    B --> C[Data quality<br/>checks]
    C --> D[Exploratory<br/>analysis]
    D --> E[Advanced SQL<br/>analysis]
    B --> F[Power BI<br/>data model]
    F --> G[DAX measures]
    G --> H[Interactive<br/>dashboard]
    E --> I[Insights &<br/>recommendations]
    H --> I
```

1. **Data modelling:** designed the star schema with keys and indexes (`01_create_schema.sql`).
2. **Data loading:** loaded the six CSVs and validated row counts (`02_load_data.sql`).
3. **Data quality:** checked nulls, duplicate keys, referential integrity, value ranges and date logic (`analysis_postgres.sql`, section 3).
4. **Exploratory analysis:** trends and breakdowns by category, tier, region, channel, product, customer and employee (section 4).
5. **Advanced analysis:** window functions, cohorts and segmentation to answer the business questions (`03_advanced_analysis_postgres.sql`).
6. **Dashboard:** built the Power BI model and report on the same schema.

## 💡 Key Insights

| # | Area | Finding |
|---|---|---|
| 1 | **Revenue trend** | Revenue is **flat over 7 years**: $10.02M in 2018 vs $10.16M in 2024. Month-over-month growth swings about ±15% with no upward trend. |
| 2 | **Retention** | The January 2018 cohort drops from **856 to 416 active customers (-51%)** one month after first purchase, then stabilises around 440–480. Retention is lost in the first 30 days. |
| 3 | **Segmentation (RFM)** | **387 "At risk" customers** spend almost as much as Champions ($52,154 vs $53,618 on average) but are becoming inactive. |
| 4 | **Discounts** | Margin falls almost linearly with discount: **38.0% at no discount → 21.9% at 15–20%**. |
| 5 | **Loss-making orders** | 1,556 orders (1.56%) lose $22,854 in total, concentrated in **Kitchen and Clothing**. |
| 6 | **Loyalty tiers** | Each tier's profit share matches its customer share (e.g. Platinum: 4.9% of customers, 4.96% of profit). Tiers don't identify more valuable customers. |
| 7 | **Shipping** | Every order priority ships in **3.48–3.56 days**. "High priority" makes no difference. |
| 8 | **Concentration** | The top 10% of customers generate only **13% of revenue**, far from the typical 80/20 pattern. |

## ✅ Recommendations

- **Fix early retention first.** Launch an onboarding programme (welcome offer, follow-up in the first 30 days) since half of new customers don't come back in month 1.
- **Win back the 387 "At risk" customers** with targeted campaigns. They are worth almost as much as the best segment.
- **Cap discounts around 10%.** Beyond that, margin drops below 30%. Audit high-discount orders in Kitchen and Clothing, where losses concentrate.
- **Redesign the loyalty programme** so higher tiers are earned by spend or frequency, and reward behaviour that increases value.
- **Connect order priority to fulfilment** or remove it, since it currently has no effect on delivery time.

## 📈 Power BI Dashboard

The report has an overview page and a three-page region drill-through, with slicers for **Year, Category, Country, Channel and Priority**.

### 1. Sales Performance Overview
KPI cards (Revenue and Gross Profit with change vs prior year, Profit Margin, Total Orders), monthly revenue and gross profit trend, revenue by channel and by region.

<p align="center"><img src="powerbi/screenshots/executive-overview.png" alt="Sales Performance Overview" width="850"></p>

### 2. Region drill-through
Right-click a region on the overview to open its detail pages, with arrow buttons to move between them.

**Channels and cities:** top channel, orders, customers, average discount, revenue split by channel and by city.

<p align="center"><img src="powerbi/screenshots/region-channels-cities.png" alt="Region detail: channels and cities" width="850"></p>

**Customers and employees:** customers and revenue by loyalty tier, gross profit by employee.

<p align="center"><img src="powerbi/screenshots/region-customers-employees.png" alt="Region detail: customers and employees" width="850"></p>

**Top products:** region revenue, margin, growth and average order value, plus the top 10 products by revenue and gross profit.

<p align="center"><img src="powerbi/screenshots/region-top-products.png" alt="Region detail: top products" width="850"></p>

**DAX measures include:** Revenue, Gross Profit, Profit Margin %, Revenue PY, Gross Profit PY, Revenue YoY %, MoM Growth %, Previous Month Revenue, Average Order Value, Average Selling Price, Average Discount, Revenue per Customer, Target Revenue, Target Achievement %, Top Channel, Total Orders, Total Customers.

📁 Report file: [`powerbi/sales-report.pbix`](powerbi/sales-report.pbix) (open with Power BI Desktop).

## 🧠 SQL Techniques

| Technique | Used in |
|---|---|
| CTEs (`WITH`) and multi-step CTEs | Cohorts, RFM, MoM growth |
| `SUM() OVER ()` | Share of total profit and customers by loyalty tier |
| `RANK() OVER (PARTITION BY …)` | Top products within each category |
| `LAG()` | Month-over-month revenue growth |
| `AVG() OVER (ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)` | 3-month rolling average |
| `DATE_TRUNC`, `EXTRACT`, date arithmetic | Cohort months, shipping delay |
| `NTILE()` | RFM scoring and customer deciles |
| `CASE` bucketing | Discount bands, RFM segments |
| `NULLIF` | Safe division |
| Joins across the star schema | All analyses |

## 📁 Repository Structure

```
sales-analytics-sql-powerbi/
├── data/                                  # Source CSV files
│   ├── FactSales.csv
│   ├── DimCustomer.csv
│   ├── DimDate.csv
│   ├── DimEmployee.csv
│   ├── DimGeography.csv
│   └── DimProduct.csv
├── sql/
│   ├── 01_create_schema.sql               # Tables, keys, indexes
│   ├── 02_load_data.sql                   # Load CSVs + row-count check
│   ├── analysis_postgres.sql              # Data quality (3.x) + EDA (4.x)
│   ├── 03_advanced_analysis_postgres.sql  # Advanced analysis (5.x)
│   └── basic_to_advance_sql_practice.sql  # Practice queries
├── powerbi/
│   ├── sales-report.pbix                  # Power BI report
│   └── screenshots/
└── README.md
```

## ▶️ How to Run

**Prerequisites:** PostgreSQL (14+), pgAdmin or psql, Power BI Desktop.

```bash
# 1. Clone the repository
git clone https://github.com/kamalthapa99/sales-analytics-sql-powerbi.git
```

```sql
-- 2. In psql (or pgAdmin › right-click database › PSQL Tool)
CREATE DATABASE sales_analysis;
\c sales_analysis
\i 'path/to/sql/01_create_schema.sql'

-- 3. Update the CSV paths in 02_load_data.sql to your data/ folder, then:
\i 'path/to/sql/02_load_data.sql'
-- Expected: FactSales 100000, DimCustomer 1500, DimDate 2557,
--           DimEmployee 50, DimGeography 40, DimProduct 200
```

4. Open `analysis_postgres.sql` and `03_advanced_analysis_postgres.sql` in a query tool and run the queries one at a time.
5. Open `powerbi/sales-report.pbix` in Power BI Desktop to explore the dashboard.

## ⚠️ Limitations

- The dataset is **synthetic**. Metrics are unusually even across channels, regions and years (margin stays between 35.4% and 35.8%), so recommendations are framed as *"if this were live operational data"*.
- 137 orders have a ship date in January 2025, outside the date table's range. `ShipDateKey` is therefore kept without a foreign-key constraint and the issue is documented.

---

<div align="center">

**Komal** · [GitHub](https://github.com/kamalthapa99)

⭐ If you found this project useful, consider giving it a star.

</div>
