/* ============================================================
   STEP 1 — CREATE DATABASE AND SCHEMA
   Run this whole file first, in this order:
   dimensions (no dependencies) -> fact table (depends on all dimensions)
   ============================================================ */

-- Run this first from psql (not inside a transaction), OR create it
-- once via pgAdmin's "Create > Database" dialog, then connect to it
-- before running the rest of this file:
--   CREATE DATABASE sales_analysis;

-- ---------- DIMENSION TABLES ----------

CREATE TABLE DimGeography (
    GeographyKey  INTEGER PRIMARY KEY,
    Country       TEXT,
    Region        TEXT,
    City          TEXT
);

CREATE TABLE DimCustomer (
    CustomerKey   INTEGER PRIMARY KEY,
    CustomerName  TEXT,
    Email         TEXT,
    Phone         BIGINT,
    SignupDate    DATE,
    GeographyKey  INTEGER REFERENCES DimGeography(GeographyKey),
    LoyaltyTier   TEXT,
    Gender        TEXT
);

CREATE TABLE DimEmployee (
    EmployeeKey   INTEGER PRIMARY KEY,
    EmployeeName  TEXT,
    HireDate      DATE,
    Role          TEXT,
    GeographyKey  INTEGER REFERENCES DimGeography(GeographyKey)
);

CREATE TABLE DimProduct (
    ProductKey    INTEGER PRIMARY KEY,
    ProductName   TEXT,
    Category      TEXT,
    SubCategory   TEXT,
    Color         TEXT,
    Size          TEXT,
    StandardCost  NUMERIC(10,2),
    ListPrice     NUMERIC(10,2)
);

CREATE TABLE DimDate (
    DateKey       INTEGER PRIMARY KEY,
    Date          DATE,
    Year          INTEGER,
    Quarter       INTEGER,
    Month         INTEGER,
    MonthName     TEXT,
    Day           INTEGER,
    DayOfWeek     INTEGER,
    IsWeekend     BOOLEAN,
    IsHoliday     BOOLEAN
);

-- ---------- FACT TABLE ----------
-- OrderDateKey and ShipDateKey both reference DimDate, but note from
-- our earlier SQLite analysis: 137 rows have a ShipDateKey (Jan 2025)
-- that falls OUTSIDE DimDate's range (2018-01-01 to 2024-12-31).
-- A strict FK constraint on ShipDateKey would reject those 137 rows
-- on load. We leave ShipDateKey un-constrained so the load succeeds,
-- and treat it as a known data-quality issue instead (see queries in
-- 03_data_quality.sql).

CREATE TABLE FactSales (
    SalesKey       INTEGER PRIMARY KEY,
    OrderDateKey   INTEGER REFERENCES DimDate(DateKey),
    ShipDateKey    INTEGER,  -- intentionally no FK constraint, see note above
    ProductKey     INTEGER REFERENCES DimProduct(ProductKey),
    CustomerKey    INTEGER REFERENCES DimCustomer(CustomerKey),
    EmployeeKey    INTEGER REFERENCES DimEmployee(EmployeeKey),
    GeographyKey   INTEGER REFERENCES DimGeography(GeographyKey),
    Quantity       INTEGER,
    UnitPrice      NUMERIC(10,2),
    Discount       NUMERIC(5,4),
    SalesAmount    NUMERIC(12,2),
    TotalCost      NUMERIC(12,2),
    Profit         NUMERIC(12,2),
    Channel        TEXT,
    PaymentMethod  TEXT,
    OrderPriority  TEXT
);

-- Helpful indexes for the joins/filters we'll run often
CREATE INDEX idx_factsales_orderdate ON FactSales(OrderDateKey);
CREATE INDEX idx_factsales_customer  ON FactSales(CustomerKey);
CREATE INDEX idx_factsales_product   ON FactSales(ProductKey);
