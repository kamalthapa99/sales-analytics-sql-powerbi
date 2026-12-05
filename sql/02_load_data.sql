/* ============================================================
   STEP 2 — LOAD YOUR CSV FILES INTO THE TABLES
   Run this AFTER 01_create_schema.sql has been run successfully.

   Load order matters: dimensions first, fact table last, since
   FactSales has foreign keys pointing at the dimension tables.
   ============================================================ */

\copy DimGeography FROM 'C:/Users/iions/Desktop/main_project/cy_tech_defending_project/DimGeography.csv' WITH (FORMAT csv, HEADER true);
\copy DimCustomer  FROM 'C:/Users/iions/Desktop/main_project/cy_tech_defending_project/DimCustomer.csv'  WITH (FORMAT csv, HEADER true);
\copy DimEmployee  FROM 'C:/Users/iions/Desktop/main_project/cy_tech_defending_project/DimEmployee.csv'  WITH (FORMAT csv, HEADER true);
\copy DimProduct   FROM 'C:/Users/iions/Desktop/main_project/cy_tech_defending_project/DimProduct.csv'   WITH (FORMAT csv, HEADER true);
\copy DimDate      FROM 'C:/Users/iions/Desktop/main_project/cy_tech_defending_project/DimDate.csv'      WITH (FORMAT csv, HEADER true);
\copy FactSales    FROM 'C:/Users/iions/Desktop/main_project/cy_tech_defending_project/FactSales.csv'    WITH (FORMAT csv, HEADER true);

-- Quick sanity check after loading — row counts should match the
-- originals: DimCustomer 1500, DimDate 2557, DimEmployee 50,
-- DimGeography 40, DimProduct 200, FactSales 100000
SELECT 'DimGeography' AS table_name, COUNT(*) FROM DimGeography
UNION ALL SELECT 'DimCustomer', COUNT(*) FROM DimCustomer
UNION ALL SELECT 'DimEmployee', COUNT(*) FROM DimEmployee
UNION ALL SELECT 'DimProduct',  COUNT(*) FROM DimProduct
UNION ALL SELECT 'DimDate',     COUNT(*) FROM DimDate
UNION ALL SELECT 'FactSales',   COUNT(*) FROM FactSales;