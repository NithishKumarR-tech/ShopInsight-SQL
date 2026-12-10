# ShopInsight-SQL

### Retail Sales and Customer Analytics using SQL

![SQL Server](https://img.shields.io/badge/Microsoft%20SQL%20Server-T--SQL-CC2927?logo=microsoftsqlserver&logoColor=white)
![Type](https://img.shields.io/badge/Project-Personal%20Portfolio-blue)

A personal portfolio project that models a small Indian e-commerce retailer in **Microsoft SQL Server** and uses **T-SQL** to answer 18 real business questions about sales, customers and products.

---

## Project Overview

The project builds a normalised relational database (`RetailSalesAnalytics`) with four tables, loads realistic synthetic data for calendar year 2025, and progresses from basic queries to window functions, views and indexes. Every revenue figure follows one consistent rule, so all reports agree with each other.

## Problem Statement

A retailer records customers, products and orders, but the raw tables do not tell management which products sell, which customers matter most, how sales move month to month, or where revenue is lost to cancellations and discounts. The goal is to turn this transactional data into reliable answers using SQL alone.

## Objectives

- Design a relational schema with correct keys and data-quality constraints.
- Load consistent, realistic sample data that includes edge cases.
- Define revenue once and apply it consistently, excluding cancelled orders.
- Demonstrate core and advanced T-SQL techniques.
- Answer practical business questions and package reusable views and indexes.

## Technologies Used

| Area | Tools |
|---|---|
| Database | Microsoft SQL Server (2016 or later) |
| Language | T-SQL |
| Client | SQL Server Management Studio (SSMS) |
| Design | Relational modelling, ER diagram (Mermaid) |
| Version control | Git / GitHub |

## Project Structure

```
ShopInsight-SQL/
├── README.md
├── ShopInsight-SQL.sql            # complete setup + all queries, in execution order
├── database/
│   ├── 01_create_database.sql
│   ├── 02_create_tables.sql
│   └── 03_insert_sample_data.sql
├── documentation/
│   ├── expected_outputs.md
│   ├── github_upload_guide.md
│   ├── project_description.md
│   ├── schema_documentation.md
│   └── validation_notes.md
├── indexes/
│   └── 12_indexes.sql
├── queries/
│   ├── 04_basic_queries.sql
│   ├── 05_aggregate_queries.sql
│   ├── 06_joins.sql
│   ├── 07_subqueries.sql
│   ├── 08_ctes_and_case.sql
│   ├── 09_window_functions.sql
│   └── 10_business_analysis.sql
└── views/
    └── 11_views.sql
```

## Database Schema

| Table | Rows | Description |
|---|---|---|
| `Customers` | 30 | Customers across 8 Indian cities (3 have never ordered) |
| `Products` | 24 | Catalogue in 6 categories (2 never sold, 1 discontinued) |
| `Orders` | 50 | Order headers for 2025: 42 Delivered, 3 Shipped, 5 Cancelled |
| `OrderDetails` | 110 | Order lines with quantity, price at sale and discount |

**Revenue definition (used everywhere):**

```
LineTotal = Quantity × UnitPrice × (1 − Discount)   -- persisted computed column, 2 decimals
Revenue   = SUM(LineTotal) for orders where OrderStatus <> 'Cancelled'
```

Full column-level details: [`documentation/schema_documentation.md`](documentation/schema_documentation.md).

### ER Diagram

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--|{ ORDERDETAILS : contains
    PRODUCTS ||--o{ ORDERDETAILS : "is sold in"

    CUSTOMERS {
        int CustomerID PK
        nvarchar FirstName
        nvarchar LastName
        nvarchar Email UK
        varchar Phone
        nvarchar City
        nvarchar State
        date SignupDate
    }
    PRODUCTS {
        int ProductID PK
        nvarchar ProductName UK
        nvarchar Category
        decimal UnitPrice
        int StockQuantity
        bit IsActive
    }
    ORDERS {
        int OrderID PK
        int CustomerID FK
        date OrderDate
        varchar OrderStatus
        varchar PaymentMethod
    }
    ORDERDETAILS {
        int OrderDetailID PK
        int OrderID FK
        int ProductID FK
        int Quantity
        decimal UnitPrice
        decimal Discount
        decimal LineTotal "computed"
    }
```

## SQL Concepts Demonstrated

| Concept | Where |
|---|---|
| `SELECT`, `WHERE`, `ORDER BY`, `DISTINCT`, `TOP`, `LIKE`, `IN`, `BETWEEN` | `04_basic_queries.sql` |
| `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `GROUP BY`, `HAVING` | `05_aggregate_queries.sql` |
| `INNER`, `LEFT`, `RIGHT`, `CROSS` and self joins; anti-joins | `06_joins.sql` |
| Scalar, `IN`, `EXISTS`/`NOT EXISTS`, derived-table and correlated subqueries | `07_subqueries.sql` |
| Single and multiple CTEs, `CASE`, conditional aggregation | `08_ctes_and_case.sql` |
| `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `LAG`, `PARTITION BY`, running totals | `09_window_functions.sql` |
| 18 business analysis queries | `10_business_analysis.sql` |
| Views (`CREATE OR ALTER VIEW`) | `11_views.sql` |
| Non-clustered indexes with `INCLUDE` columns | `12_indexes.sql` |
| PK, FK, `UNIQUE`, `CHECK`, `DEFAULT`, persisted computed column | `02_create_tables.sql` |

## Business Questions Answered

1. What were total revenue, orders, units and average order value? (BQ1)
2. How did sales move month by month? (BQ2) and by quarter? (BQ3)
3. Who are the top 5 customers? (BQ4)
4. Which products sell the most units? (BQ5)
5. Which categories bring the most revenue? (BQ6)
6. How do cities compare? (BQ7)
7. What is the average order value? (BQ8)
8. Which customers have never ordered? (BQ9)
9. Which products have never sold? (BQ10)
10. Who are the top 3 customers in each city? (BQ11)
11. What is the cancellation rate, overall and by payment method? (BQ12)
12. What share of buyers are repeat buyers? (BQ13)
13. How much revenue is given away as discounts per category? (BQ14)
14. Which payment methods do customers prefer? (BQ15)
15. How many days pass between repeat orders? (BQ16)
16. Which well-selling products need restocking? (BQ17)
17. Which days of the week bring the most revenue? (BQ18)

Plus customer value segmentation, activity status (Active / At Risk / Lapsed), month-over-month growth, cumulative customer spend and spend quartiles in files 08 and 09.

## How to Run

**Prerequisites:** SQL Server 2016 or later (Express or Developer edition is fine) and SSMS.

**Option A: one file**
1. Open `ShopInsight-SQL.sql` in SSMS.
2. Press **F5**. The script creates the database, tables, data, views and indexes, then runs every query.

**Option B: step by step**
Run the files in number order: `01` → `02` → `03` (in `database/`), then any of `04`–`12` (in `queries/`, `views/` and `indexes/`). Files `04`–`12` only need `01`–`03` to have run first.

> ⚠️ `01_create_database.sql` drops and recreates `RetailSalesAnalytics` if it already exists.

**Quick check:** after `03`, the row counts should be Customers 30, Products 24, Orders 50, OrderDetails 110.

## Sample Outputs

Calculated independently from the sample data (see [`documentation/expected_outputs.md`](documentation/expected_outputs.md) for all expected results and how they were produced).

### Total revenue (BQ1)

| CompletedOrders | PayingCustomers | UnitsSold | TotalRevenue | AvgOrderValue |
|---|---|---|---|---|
| 45 | 27 | 193 | 268357.60 | 5963.50 |

### Revenue by category (BQ6)

| Category | UnitsSold | Revenue |
|---|---|---|
| Electronics | 40 | 91097.80 |
| Clothing | 48 | 78879.85 |
| Home & Kitchen | 36 | 55235.40 |
| Beauty & Personal Care | 39 | 17460.30 |
| Sports & Fitness | 11 | 13030.00 |
| Books | 19 | 12654.25 |

### Top 5 customers (BQ4)

| CustomerID | CustomerName | City | CompletedOrders | TotalSpend |
|---|---|---|---|---|
| 25 | Arnav Banerjee | Kolkata | 2 | 21862.20 |
| 1 | Arjun Ramesh | Chennai | 2 | 21372.40 |
| 17 | Amit Verma | Delhi | 2 | 20512.90 |
| 11 | Rohan Shetty | Bengaluru | 1 | 19024.20 |
| 20 | Kavya Reddy | Hyderabad | 1 | 18229.40 |

### Products never sold (BQ10)

| ProductID | ProductName | Category | StockQuantity |
|---|---|---|---|
| 15 | Winter Jacket | Clothing | 8 |
| 21 | Cricket Bat | Sports & Fitness | 14 |

## Key Learnings

- Putting the revenue formula in a **persisted computed column** removed the risk of different queries calculating revenue differently.
- Filtering cancelled orders inside a `LEFT JOIN ... ON` clause (not in `WHERE`) keeps customers with no purchases in the result.
- `NOT EXISTS` is safer than `NOT IN` when the subquery could return `NULL`.
- `ROW_NUMBER`, `RANK` and `DENSE_RANK` behave differently on ties, which matters for "top N" questions.
- SQL Server does not index foreign keys automatically, so join columns need deliberate indexes.
- Deliberate edge cases in test data (non-buyers, unsold products, cancellations) expose query mistakes early.

## Validation Status

The scripts were checked with a T-SQL parser and the query logic was cross-checked against an independent calculation, but they have **not yet been executed on SQL Server**. See [`documentation/validation_notes.md`](documentation/validation_notes.md) for exactly what was checked and a checklist to confirm the results in SSMS.

## Data Disclaimer

All names, e-mail addresses (`example.com`) and phone numbers are fictional and generated for this project.

## Author

**Nithish Kumar R** · B.Tech Artificial Intelligence and Data Science (2027)
GitHub: [NithishKumarR-tech](https://github.com/NithishKumarR-tech)

*This is a personal portfolio project and was not developed for any employer.*
