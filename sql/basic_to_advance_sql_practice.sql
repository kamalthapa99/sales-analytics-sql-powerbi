SELECT * FROM factsales LIMIT 10;
select * from dimcustomer limit 10;
select * from dimdate limit 10;
select * from dimemployee limit 10;

select 
c.customername,
g.region
FROM dimcustomer c
JOIN dimgeography g ON c.geographykey = g.geographykey
group by c.customername, g.region;

--select the number of customers in each region
select
count(*) as num_customers,
g.region
FROM dimcustomer c
JOIN dimgeography g ON c.geographykey = g.geographykey
group by g.region;

--analyze the sales by region
select
sum(s.salesamount) as total_sales,
g.region
FROM factsales s
JOIN dimgeography g ON s.geographykey = g.geographykey
group by g.region;

--cte for sales by region
with sales_by_region as (
select
sum(s.salesamount) as total_sales,
g.region
FROM factsales s
JOIN dimgeography g ON s.geographykey = g.geographykey
group by g.region
)
select * from sales_by_region
order by total_sales desc;

---cte for sales by region and loyalty tier
with sales_by_region_loyalty as (
select 
sum(s.salesamount) as total_sales,
g.region,
c.loyaltytier
FROM factsales s
JOIN dimgeography g ON s.geographykey = g.geographykey
JOIN dimcustomer c ON s.customerkey = c.customerkey
group by g.region, c.loyaltytier
)
select * from sales_by_region_loyalty
order by total_sales desc;

---cte for sales by region and loyalty tier with percentage of total sales
with sales_by_region_loyalty as (
select
sum(s.salesamount) as total_sales,
g.region,
c.loyaltytier
FROM factsales s
JOIN dimgeography g ON s.geographykey = g.geographykey
JOIN dimcustomer c ON s.customerkey = c.customerkey
group by g.region, c.loyaltytier
)
select
region,
loyaltytier,
total_sales,
ROUND(total_sales / SUM(total_sales) OVER () * 100, 2) as percent_of_total_sales
from sales_by_region_loyalty
order by percent_of_total_sales asc;

--window function to calculate the cumulative sales by region and loyalty tier
with sales_by_region_loyalty as (
select
sum(s.salesamount) as total_sales,
g.region,
c.loyaltytier
FROM factsales s
JOIN dimgeography g ON s.geographykey = g.geographykey
JOIN dimcustomer c ON s.customerkey = c.customerkey
group by g.region, c.loyaltytier
)
select
region,
loyaltytier,
total_sales,
ROUND(SUM(total_sales) OVER (PARTITION BY region ORDER BY loyaltytier) / SUM(total_sales) OVER (PARTITION BY region) * 100, 2) as cumulative_percent_of_total_sales
from sales_by_region_loyalty
order by cumulative_percent_of_total_sales desc;

select
region,
sum(s.salesamount) as total_sales
from factsales s
join dimgeography g on s.geographykey = g.geographykey
group by region;

--window function to calculate the cumulative sales by region
select
region,
sum(s.salesamount) as total_sales,
ROUND(SUM(sum(s.salesamount)) OVER (ORDER BY region) / SUM(sum(s.salesamount)) OVER () * 100, 2) as cumulative_percent_of_total_sales
from factsales s
join dimgeography g on s.geographykey = g.geographykey
group by region;


--window function to calculate the cumulative sales by region and loyalty tier
select
region,
loyaltytier,
sum(s.salesamount) as total_sales,
ROUND(SUM(sum(s.salesamount)) OVER (PARTITION BY region ORDER BY loyaltytier) / SUM(sum(s.salesamount)) OVER (PARTITION BY region) * 100, 2) as cumulative_percent_of_total_sales
from factsales s
join dimgeography g on s.geographykey = g.geographykey
join dimcustomer c on s.customerkey = c.customerkey
group by region, loyaltytier
order by cumulative_percent_of_total_sales desc;

select
REGION,
loyaltytier,
sum(s.salesamount) as total_sales,
SUM(sum(s.salesamount)) OVER (PARTITION BY region ORDER BY loyaltytier) as cumulative_sales
FROM factsales s
join dimgeography g on s.geographykey = g.geographykey
join dimcustomer c on s.customerkey = c.customerkey
group by region, loyaltytier
order by cumulative_sales desc;
--explore the relationship between discount and profit
select
discount,
profit
from factsales
where discount > 0
