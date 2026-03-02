queries/
│
├── 01_change_over_time.sql
# analysing trends changing over time
select
DATE_FORMAT(order_date,'%Y-%m-%d') as order_date, 
sum(sales_amount) as total_sales,
count(distinct customer_key) as total_customers,
sum(quantity) as total_quantity
from datawarehouseanalytics.fact_sales
where order_date is not null and order_date <> ''
group by DATE_FORMAT(order_date,'%Y-%m-%d') 
ORDER BY DATE_FORMAT(order_date,'%Y-%m-%d') 

├── 02_cumulative_analysis.sql
#calculate the total sales per month and the running total of sales over time

select order_date,
total_sales,
sum(total_sales) over (partition by order_date order by order_date) as running_total_sales,
avg(avg_price) over (partition by order_date order by order_date) as moving_total_sales,
from
(
select 
date_format(order_date,'%Y-%m-%d') as order_date,
sum(sales_amount) as total_sales,
avg(price) as avg_price
from datawarehouseanalytics.fact_sales
where order_date is not null and order_date <> ''
group by DATE_FORMAT(order_date,'%Y-%m-%d')
 )t

├── 03_performance_analysis.sql
/*analyze the yearly performance of products by comparing their sales
to both the average sales performance of the product and the previous year's sales*/
with yearly_product_sales as (
select
year(order_date)as order_year,
p.product_name,
sum(f.sales_amount) as current_sales
from  datawarehouseanalytics.fact_sales f
left join datawarehouseanalytics.dim_products p
on f.product_key = p.product_key
where f.order_date is not null and order_date <> ''
group by year(f.order_date),p.product_name
)
select 
order_year,
product_name,
current_sales,
avg(current_sales) over(partition by product_name) avg_sales,
current_sales - avg(current_sales) over(partition by product_name) as diff_avg,
case when current_sales - avg(current_sales) over(partition by product_name) > 0 then 'Above Avg'
      when current_sales - avg(current_sales) over(partition by product_name) <0 then 'below Avg'
      else 'Avg'
end avg_change,
-year-over-year-analysis
lag(current_sales) over(partition by product_name order by order_year)  py_sales,
current_sales - lag(current_sales) over(partition by product_name order by order_year) as diff_py,
case when current_sales - lag(current_sales) over(partition by product_name order by order_year) > 0 then 'increase '
     when current_sales - lag(current_sales) over(partition by product_name order by order_year) < 0 then 'decrease'
     else 'no change'
end py_change
from yearly_product_sales
order by product_name, order_year

├── 04_part_to_whole.sql
with category_sales as( 
select
category,
sum(sales_amount) total_sales
from datawarehouseanalytics.fact_sales f
left join datawarehouseanalytics.dim_products p
on p.product_key = f.product_key
group by category)
select 
category,
total_sales,
sum(total_sales) over () overall_sales,
concat(round((cast(total_sales as float) / sum(total_sales) over()) *100, 2) , '%a') as percentage_of_total
from category_sales
order by total_sales desc
/*segment products into cost ranges and count how many products fall into each segment*/
with product_segments as (
select
product_key,
product_name,
cost,
case when cost < 100 then 'below 100'
	when cost between 100 and 500 then '100-500'
    when cost between 500 and 1000 then '500-1000'
    else 'above 1000'
end cost_range
from datawarehouseanalytics.dim_products)

select
cost_range,
count(product_key) as total_products
from product_segments
group by cost_range
order by total_products desc


├── 05_data_segmentation.sql

/* GROUP customers into three segments based on their spending behaviour
-vip: atleast 12 months of history and spending more than 5000
-regular:atleast 12 months of history but spending 5000 or less
-new: lifespan less than 12 months
and find the total number of customers by each group*/
with customer_spending as(
select
c.customer_key,
sum(f.sales_amount) as total_spending,
min(order_date) as first_order,
max(order_date) as last_order,
timestampdiff(month,min(order_date), max(order_date)) as lifespan
from datawarehouseanalytics.fact_sales f
left join datawarehouseanalytics.dim_customers c
on f.customer_key = c.customer_key
group by c.customer_key
)
select
customer_segment,
count(customer_key) as total_customers
from (
select
customer_key,
total_spending,
lifespan,
case when lifespan >= 12 and total_spending > 5000 then 'vip'
     when lifespan >= 12 and total_spending <= 5000 then 'regular'
     else 'new'
end customer_segment
from customer_spending)t
group by customer_segment
order by total_customers desc

├── 06_reporting.sql
#CUSTOMER REPORT
create view datawarehouseanalytics.report_customers as 
with base_query as (
#1) base query: retrives core columns from tables
select
f.order_number,
f.product_key,
f.order_date,
f.sales_amount,
f.quantity,
c.customer_key,
c.customer_number,
concat(c.first_name, ' ',c.last_name) as customer_name,
timestampdiff(year, c.birthdate, curdate()) age
from datawarehouseanalytics.fact_sales f
left join datawarehouseanalytics.dim_customers c
on c.customer_key = f.customer_key
where order_date is not null)

, customer_aggregation as (
#2) customer aggregation
select
customer_key,
customer_number,
customer_name,
age,
count(distinct order_number) as total_orders,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
count(distinct product_key) as total_products,
max(order_date) as last_order_date,
timestampdiff(month, min(order_date), max(order_date)) as lifespan
from base_query
group by 
  customer_key,
  customer_number,
  customer_name,
  age
)
#3) final query
select
customer_key,
customer_number,
customer_name,
age,
case when age < 20 then 'under 20'
     when age between 20 and 29 then '20-29'
	 when age between 30 and 39 then '30-39'
	 when age between 40 and 49 then '40-49'
     else '50 and above'
end as age_group,
case when lifespan >= 12 and total_sales > 5000 then 'vip'
	when lifespan >= 12 and total_sales <= 5000 then 'Regular'
    else 'new'
 end as customer_segment,
 last_order_date,
 timestampdiff(month,last_order_date, curdate()) as recency,
total_orders,
total_sales,
total_quantity,
total_products,
lifespan,
-- compute average order value (avo)
case when total_sales = 0 then 0
   else total_sales / total_orders end  as avg_order_value,
-- compute average monthly spend
case when lifespan = 0 then total_sales
      else total_sales / lifespan end as avg_monthly_spend
from customer_aggregation
report_customers

#PRODUCT REPORT
create view datawarehouseanalytics.dim_products as 
with base_query as (
/*1) base query: retrives core columns from fact_sales and dim_products*/
select f.order_number,
f.order_date,
f.customer_key,
f.sales_amount,
f.quantity,
p.product_key,
p.product_name,
p.category,
p.subcategory,
p.cost
from datawarehouseanalytics.fact_sales f
left join datawarehouseanalytics.dim_products p
 on f.product_key = p.product_key
 where order_date is not null
 ),
 product_aggregations as (
 /* product aggregations : summarizes key metrics at the product level*/
 select
 product_key,
 product_name,
 category,
 subcategory,
 cost,
timestampdiff(month, min(order_date), max(order_date)) as lifespan,
max(order_date) as last_sale_date,
count(distinct order_number) as total_orders,
count(distinct customer_key ) as total_customers,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
round(avg(casr(sales_amount as float) / nullif(quantity,0)),1) as avg_selling_price

from base_query
group by 
  product_key,
  product_name,
  category,
  subcategory,
  cost
  )
  #3) final query
  select
  product_key,
  product_name,
  category,
  cost,
  ;ast_sale_date,
   timestampdiff(month,last_order_date, curdate()) as recency_in_months,
   case 
       when total_sales > 50000 then 'high-performce'
       when total_sales >= 10000 then 'mid-Range'
       else 'low-performaner'
	end as product ssegment
    lifespan,
    total_orders,
    total_sales,
    total_quantity,
    total_customers,
    avg_selling_price,
    -- avg monthly revenue
    case 
         when total_orders = 0 then 0
         else total_sales / total_orders
	 end as avg_order_revenue,
	case
         when lifespan = 0 then total sales
         else total_sales / lifespan 
		end as avg_monthly_revenue
	from product_aggregations

  
 
