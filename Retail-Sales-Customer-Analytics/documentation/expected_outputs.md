# Expected Outputs

> **How these were produced:** calculated independently with a Python script from the same sample data (same revenue rule and rounding). They were **not** captured from SQL Server. When you run the scripts in SSMS, your results should match these numbers exactly; if anything differs, check the steps in `documentation/validation_notes.md`.

## Row counts after `03_insert_sample_data.sql`

| Table | Rows |
|---|---|
| Customers | 30 |
| Products | 24 |
| Orders | 50 |
| OrderDetails | 110 |

## 5.2 Orders by status

| OrderStatus | OrderCount |
|---|---|
| Delivered | 42 |
| Cancelled | 5 |
| Shipped | 3 |

## BQ1 KPI summary

| CompletedOrders | PayingCustomers | UnitsSold | TotalRevenue | AvgOrderValue |
|---|---|---|---|---|
| 45 | 27 | 193 | 268357.60 | 5963.50 |

## BQ2 Monthly sales trend

| SalesMonth | Orders | UnitsSold | Revenue |
|---|---|---|---|
| 2025-01 | 4 | 20 | 14405.45 |
| 2025-02 | 5 | 20 | 19691.40 |
| 2025-03 | 5 | 23 | 26965.80 |
| 2025-04 | 2 | 11 | 19064.70 |
| 2025-05 | 4 | 13 | 25807.90 |
| 2025-06 | 1 | 2 | 898.00 |
| 2025-07 | 5 | 15 | 32318.65 |
| 2025-08 | 3 | 14 | 15186.65 |
| 2025-09 | 3 | 8 | 10152.60 |
| 2025-10 | 3 | 18 | 17012.50 |
| 2025-11 | 3 | 10 | 15845.65 |
| 2025-12 | 7 | 39 | 71008.30 |

## BQ4 Top 5 customers

| CustomerID | CustomerName | City | CompletedOrders | TotalSpend |
|---|---|---|---|---|
| 25 | Arnav Banerjee | Kolkata | 2 | 21862.20 |
| 1 | Arjun Ramesh | Chennai | 2 | 21372.40 |
| 17 | Amit Verma | Delhi | 2 | 20512.90 |
| 11 | Rohan Shetty | Bengaluru | 1 | 19024.20 |
| 20 | Kavya Reddy | Hyderabad | 1 | 18229.40 |

## BQ5 Top 5 best-selling products (ties on units broken by revenue)

| ProductID | ProductName | Category | UnitsSold | Revenue |
|---|---|---|---|---|
| 14 | Running Shoes | Clothing | 21 | 58180.60 |
| 23 | Sunscreen SPF 50 | Beauty & Personal Care | 21 | 9092.25 |
| 12 | Cotton T-Shirt | Clothing | 19 | 8932.10 |
| 22 | Face Wash | Beauty & Personal Care | 15 | 4171.05 |
| 2 | Bluetooth Speaker | Electronics | 11 | 19490.25 |

## BQ6 Revenue by category

| Category | UnitsSold | Revenue |
|---|---|---|
| Electronics | 40 | 91097.80 |
| Clothing | 48 | 78879.85 |
| Home & Kitchen | 36 | 55235.40 |
| Beauty & Personal Care | 39 | 17460.30 |
| Sports & Fitness | 11 | 13030.00 |
| Books | 19 | 12654.25 |

## BQ7 City-wise sales

| City | BuyingCustomers | CompletedOrders | Revenue |
|---|---|---|---|
| Chennai | 6 | 8 | 53952.00 |
| Bengaluru | 5 | 10 | 50305.15 |
| Delhi | 3 | 7 | 43507.65 |
| Mumbai | 5 | 9 | 39827.05 |
| Hyderabad | 3 | 5 | 33960.70 |
| Kolkata | 3 | 4 | 28950.25 |
| Pune | 2 | 2 | 17854.80 |

## BQ8 Average order value

| CompletedOrders | AvgOrderValue | SmallestOrder | LargestOrder |
|---|---|---|---|
| 45 | 5963.50 | 599.00 | 19024.20 |

## BQ9 Customers with no orders

| CustomerID | CustomerName | City |
|---|---|---|
| 28 | Gokul Prakash | Coimbatore |
| 29 | Ishita Mehta | Delhi |
| 30 | Varun Iyer | Hyderabad |

## BQ10 Products never sold

| ProductID | ProductName | Category | StockQuantity |
|---|---|---|---|
| 15 | Winter Jacket | Clothing | 8 |
| 21 | Cricket Bat | Sports & Fitness | 14 |

## BQ11 Top 3 customers per city

| City | CityRank | CustomerID | CustomerName | TotalSpend |
|---|---|---|---|---|
| Bengaluru | 1 | 11 | Rohan Shetty | 19024.20 |
| Bengaluru | 2 | 9 | Vikram Hegde | 12040.30 |
| Bengaluru | 3 | 7 | Rahul Sharma | 8754.30 |
| Chennai | 1 | 1 | Arjun Ramesh | 21372.40 |
| Chennai | 2 | 4 | Divya Krishnan | 8889.00 |
| Chennai | 3 | 6 | Lakshmi Narayanan | 7675.30 |
| Delhi | 1 | 17 | Amit Verma | 20512.90 |
| Delhi | 2 | 19 | Rohit Malhotra | 13117.60 |
| Delhi | 3 | 18 | Neha Gupta | 9877.15 |
| Hyderabad | 1 | 20 | Kavya Reddy | 18229.40 |
| Hyderabad | 2 | 21 | Suresh Naidu | 10110.75 |
| Hyderabad | 3 | 22 | Harini Varma | 5620.55 |
| Kolkata | 1 | 25 | Arnav Banerjee | 21862.20 |
| Kolkata | 2 | 27 | Sourav Das | 4999.00 |
| Kolkata | 3 | 26 | Riya Chatterjee | 2089.05 |
| Mumbai | 1 | 13 | Pooja Desai | 16083.55 |
| Mumbai | 2 | 15 | Meera Kulkarni | 9280.30 |
| Mumbai | 3 | 12 | Aditya Patil | 8369.20 |
| Pune | 1 | 24 | Shruti Deshpande | 10785.25 |
| Pune | 2 | 23 | Tejas Kale | 7069.55 |

## BQ12 Cancellation rate (first row)

All methods: 50 orders, 5 cancelled, cancellation rate 10.00%.

## BQ13 Repeat vs one-time buyers

| BuyerType | Customers |
|---|---|
| Repeat buyer | 13 |
| One-time buyer | 14 |

