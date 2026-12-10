# Database Schema Documentation

**Database:** `RetailSalesAnalytics` · **Platform:** Microsoft SQL Server 2016+ · **Schema:** `dbo`

## Relationships

| Parent | Child | Foreign key | Cardinality | Meaning |
|---|---|---|---|---|
| Customers | Orders | `Orders.CustomerID` | 1 : 0..many | A customer can place zero or more orders |
| Orders | OrderDetails | `OrderDetails.OrderID` | 1 : 1..many | Every order has at least one line |
| Products | OrderDetails | `OrderDetails.ProductID` | 1 : 0..many | A product can appear on many order lines |

`Orders` ↔ `Products` is many-to-many, resolved by the `OrderDetails` bridge table. The design is in third normal form: customer and product attributes are stored once and referenced by key.

## Customers

| Column | Data type | Null | Constraint / note |
|---|---|---|---|
| CustomerID | INT | No | **PK** (`PK_Customers`) |
| FirstName | NVARCHAR(50) | No | |
| LastName | NVARCHAR(50) | No | |
| Email | NVARCHAR(100) | No | **UNIQUE** (`UQ_Customers_Email`); CHECK basic e-mail pattern |
| Phone | VARCHAR(15) | Yes | |
| City | NVARCHAR(50) | No | Indexed (`IX_Customers_City`) |
| State | NVARCHAR(50) | No | |
| SignupDate | DATE | No | |

## Products

| Column | Data type | Null | Constraint / note |
|---|---|---|---|
| ProductID | INT | No | **PK** (`PK_Products`) |
| ProductName | NVARCHAR(100) | No | **UNIQUE** (`UQ_Products_Name`) |
| Category | NVARCHAR(50) | No | Indexed (`IX_Products_Category`) |
| UnitPrice | DECIMAL(10,2) | No | CHECK `> 0` · current list price |
| StockQuantity | INT | No | DEFAULT 0 · CHECK `>= 0` |
| IsActive | BIT | No | DEFAULT 1 · 0 = discontinued |

## Orders

| Column | Data type | Null | Constraint / note |
|---|---|---|---|
| OrderID | INT | No | **PK** (`PK_Orders`) |
| CustomerID | INT | No | **FK** → `Customers.CustomerID`; indexed |
| OrderDate | DATE | No | Indexed (`IX_Orders_OrderDate`) |
| OrderStatus | VARCHAR(20) | No | DEFAULT 'Delivered' · CHECK IN ('Delivered', 'Shipped', 'Cancelled') |
| PaymentMethod | VARCHAR(20) | No | CHECK IN ('UPI', 'Credit Card', 'Debit Card', 'Net Banking', 'Cash on Delivery') |

## OrderDetails

| Column | Data type | Null | Constraint / note |
|---|---|---|---|
| OrderDetailID | INT | No | **PK** (`PK_OrderDetails`) |
| OrderID | INT | No | **FK** → `Orders.OrderID` |
| ProductID | INT | No | **FK** → `Products.ProductID`; indexed |
| Quantity | INT | No | CHECK `> 0` |
| UnitPrice | DECIMAL(10,2) | No | CHECK `> 0` · price at time of sale |
| Discount | DECIMAL(4,2) | No | DEFAULT 0 · CHECK 0 to 0.50 (0.10 = 10%) |
| LineTotal | DECIMAL(12,2) | — | **Persisted computed:** `CAST(Quantity * UnitPrice * (1 - Discount) AS DECIMAL(12,2))` |

Additional rule: `UNIQUE (OrderID, ProductID)` stops the same product appearing twice on one order.

## Business Rules

1. **Revenue** = `SUM(OrderDetails.LineTotal)` for orders with `OrderStatus <> 'Cancelled'` (Delivered + Shipped).
2. **Completed order** = an order that is not Cancelled.
3. **Average order value** = completed revenue ÷ number of completed orders.
4. **Never sold** = product with no line on any completed order.
5. Cancelled orders stay in the data (for cancellation-rate analysis) but never count toward revenue, units sold or spend.

## Views

| View | Grain | Purpose |
|---|---|---|
| `vw_SalesLineItems` | Completed order line | Joined line-level data with the cancelled filter applied |
| `vw_CustomerSummary` | Customer | Orders, spend, first and last order date (non-buyers included) |
| `vw_MonthlySales` | Month | Orders, units, revenue per `yyyy-mm` |
| `vw_ProductPerformance` | Product | Units and revenue (unsold products shown with 0) |

## Indexes

| Index | Table (key) | Included columns | Supports |
|---|---|---|---|
| Clustered PKs | all tables | — | Primary-key lookups |
| `UQ_OrderDetails_Order_Product` | OrderDetails (OrderID, ProductID) | — | Joins from Orders to OrderDetails |
| `IX_Orders_CustomerID` | Orders (CustomerID) | OrderDate, OrderStatus | Customer joins and history |
| `IX_Orders_OrderDate` | Orders (OrderDate) | CustomerID, OrderStatus, PaymentMethod | Monthly / quarterly reports |
| `IX_OrderDetails_ProductID` | OrderDetails (ProductID) | OrderID, Quantity, UnitPrice, Discount | Product sales analysis |
| `IX_Customers_City` | Customers (City) | — | City reports |
| `IX_Products_Category` | Products (Category) | ProductName, UnitPrice | Category reports |

## Sample Data Design

- 30 customers in 8 cities; customers 28–30 joined in late 2025 and have no orders.
- 24 products in 6 categories; Winter Jacket (15, discontinued) and Cricket Bat (21) were never sold.
- 50 orders dated 2025-01-07 to 2025-12-24: 42 Delivered, 3 Shipped, 5 Cancelled.
- 110 order lines, 1–4 products per order, discounts of 0%, 5%, 10% or 15%.
