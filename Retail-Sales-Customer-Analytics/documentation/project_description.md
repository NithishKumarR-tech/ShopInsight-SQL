# Project Description Texts

## GitHub repository description (short, for the "About" box)

Retail sales and customer analytics in Microsoft SQL Server: normalised 4-table schema, synthetic 2025 data, and 18 T-SQL business queries using joins, CTEs, window functions, views and indexes.

**Suggested topics/tags:** `sql` `sql-server` `tsql` `data-analysis` `database-design` `window-functions` `portfolio-project`

## How SQL was applied (for job applications, ~300 words)

Retail Sales and Customer Analytics is a personal portfolio project I built to practise applying SQL to realistic business questions using Microsoft SQL Server and T-SQL.

I began by designing a normalised relational database with four tables: Customers, Products, Orders and OrderDetails. I defined primary keys, foreign keys, and UNIQUE, CHECK and DEFAULT constraints so that invalid data, such as negative prices, unknown order statuses or duplicate e-mail addresses, is rejected by the database itself. To keep revenue calculations consistent, I added a persisted computed column, LineTotal, which multiplies quantity by unit price after discount. Every revenue query uses this column and excludes cancelled orders, so all reports agree with each other.

I then created a synthetic dataset of 30 customers across eight Indian cities, 24 products in six categories, 50 orders and 110 order lines for 2025. The data deliberately includes customers who never ordered, products that never sold and cancelled orders, so that edge cases could be tested.

Using this database, I wrote queries that progress from filtering and sorting to aggregation with GROUP BY and HAVING; inner, left, right, cross and self joins; correlated subqueries and NOT EXISTS checks; common table expressions; and CASE-based customer segmentation. I used window functions such as ROW_NUMBER, RANK, DENSE_RANK, NTILE and LAG to rank products within categories, find the top three customers in each city, calculate running totals and measure month-over-month change.

The project answers 18 business questions, including monthly sales trends, revenue by category and city, average order value, cancellation rate, repeat-buyer share, discount impact and restock alerts. I also created reusable views and non-clustered indexes on foreign-key and date columns, and documented the schema, business rules and expected results.

This project strengthened my ability to translate business requirements into accurate, well-documented SQL and to check results against clearly defined rules.
