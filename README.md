# advanced-sql-anlaytics-project
🔎 Project Overview

This project demonstrates advanced SQL techniques applied to a structured sales dataset to generate business insights.

The goal of this project is to analyze transactional data and extract meaningful metrics that help in:

Tracking business growth

Evaluating performance

Understanding customer behavior

Supporting data-driven decision making

This project focuses on analytical SQL queries rather than basic CRUD operations.

🗂 Dataset Description

The dataset contains transactional sales data with the following fields:

order_id

order_date

customer_id

product_id

category

quantity

revenue

region

The data simulates an e-commerce or retail sales environment.

🛠 SQL Concepts & Techniques Used

Aggregations (SUM, AVG, COUNT)

GROUP BY and HAVING

Common Table Expressions (CTEs)

Window Functions

Ranking Functions (RANK, DENSE_RANK)

Running Totals

Date Functions

Case Statements

Percentage Calculations

Subqueries

📈 Analysis Performed
1️⃣ Change Over Time Analysis

Analyzed business growth trends over time.

Key Metrics:

Monthly Revenue Growth

Year-over-Year Comparison

Order Volume Trends

Example:

SELECT 
    DATE_TRUNC('month', order_date) AS month,
    SUM(revenue) AS total_revenue
FROM sales
GROUP BY 1
ORDER BY 1;
2️⃣ Cumulative Analysis

Used window functions to calculate running totals and cumulative metrics.

Key Insights:

Cumulative Revenue Growth

Running Order Count

Example:

SELECT 
    order_date,
    SUM(revenue) OVER (ORDER BY order_date) AS cumulative_revenue
FROM sales;
3️⃣ Performance Analysis

Evaluated performance at different levels.

Analyzed:

Top Performing Products

Best Performing Regions

Customer Lifetime Value

Revenue per Customer

Used ranking functions to identify top contributors.

4️⃣ Part-to-Whole Analysis

Calculated contribution percentages.

Examples:

Revenue contribution by category

Region-wise revenue share

Product share in total sales

Used percentage formulas with window functions.

5️⃣ Data Segmentation

Segmented customers and products based on revenue patterns.

Examples:

High, Medium, Low value customers

Revenue buckets

Regional segmentation

Used CASE statements and grouping logic.

6️⃣ Reporting & KPI Queries

Created structured queries for reporting purposes.

Generated KPIs such as:

Total Revenue

Total Orders

Average Order Value

Top Category

Monthly Growth Rate

📊 Key Business Insights

Identified revenue growth trends across months.

Discovered top-performing products contributing majority of sales.

Found customer segments generating highest revenue.

Highlighted regions with performance gaps.
