/* =============================================================================
   File    : queries/04_basic_queries.sql
   Concepts: SELECT, WHERE, ORDER BY, DISTINCT, TOP, LIKE, IN, BETWEEN
   Revenue rule used throughout the project:
       Revenue = SUM(OrderDetails.LineTotal) for orders WHERE OrderStatus <> 'Cancelled'
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- 4.1 All customers, sorted alphabetically by last name then first name
SELECT CustomerID, FirstName, LastName, City, State, SignupDate
FROM dbo.Customers
ORDER BY LastName, FirstName;

-- 4.2 Customers in Chennai (simple equality filter)
SELECT CustomerID, FirstName + ' ' + LastName AS CustomerName, Email
FROM dbo.Customers
WHERE City = N'Chennai'
ORDER BY CustomerID;

-- 4.3 Premium products: list price above Rs. 2,000, most expensive first
SELECT ProductID, ProductName, Category, UnitPrice
FROM dbo.Products
WHERE UnitPrice > 2000
ORDER BY UnitPrice DESC;

-- 4.4 Unique product categories
SELECT DISTINCT Category
FROM dbo.Products
ORDER BY Category;

-- 4.5 Unique city/state combinations where customers live
SELECT DISTINCT City, State
FROM dbo.Customers
ORDER BY City;

-- 4.6 Orders placed in Q1 2025.
--     ">= start AND < next period start" is the safe pattern for date ranges.
SELECT OrderID, CustomerID, OrderDate, OrderStatus
FROM dbo.Orders
WHERE OrderDate >= '2025-01-01' AND OrderDate < '2025-04-01'
ORDER BY OrderDate, OrderID;

-- 4.7 Cancelled orders (kept in the data, excluded from revenue)
SELECT OrderID, CustomerID, OrderDate, PaymentMethod
FROM dbo.Orders
WHERE OrderStatus = 'Cancelled'
ORDER BY OrderDate;

-- 4.8 Pattern matching: products whose name contains 'Set'
SELECT ProductID, ProductName, UnitPrice
FROM dbo.Products
WHERE ProductName LIKE N'%Set%';

-- 4.9 Top 5 most expensive products
SELECT TOP (5) ProductID, ProductName, Category, UnitPrice
FROM dbo.Products
ORDER BY UnitPrice DESC, ProductID;

-- 4.10 Orders paid digitally with UPI or Credit Card (IN list)
SELECT OrderID, OrderDate, PaymentMethod, OrderStatus
FROM dbo.Orders
WHERE PaymentMethod IN ('UPI', 'Credit Card')
ORDER BY OrderDate;

-- 4.11 Budget products priced between Rs. 500 and Rs. 1,500 (inclusive)
SELECT ProductID, ProductName, Category, UnitPrice
FROM dbo.Products
WHERE UnitPrice BETWEEN 500 AND 1500
ORDER BY UnitPrice;

-- 4.12 Discontinued (inactive) products
SELECT ProductID, ProductName, Category, StockQuantity
FROM dbo.Products
WHERE IsActive = 0;
GO
