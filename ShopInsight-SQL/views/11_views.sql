/* =============================================================================
   File    : views/11_views.sql
   Purpose : Reusable views that hide join logic and apply the revenue rule once.
   Requires: SQL Server 2016 SP1+ for CREATE OR ALTER.
   Note    : CREATE VIEW must be the only statement in its batch, hence the GOs.
   ============================================================================= */
USE RetailSalesAnalytics;
GO

/* View 1: one row per completed (non-cancelled) order line, fully described */
CREATE OR ALTER VIEW dbo.vw_SalesLineItems
AS
SELECT o.OrderID, o.OrderDate, o.OrderStatus, o.PaymentMethod,
       c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName, c.City, c.State,
       p.ProductID, p.ProductName, p.Category,
       od.Quantity, od.UnitPrice, od.Discount, od.LineTotal
FROM dbo.Orders AS o
INNER JOIN dbo.Customers    AS c  ON c.CustomerID = o.CustomerID
INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
INNER JOIN dbo.Products     AS p  ON p.ProductID  = od.ProductID
WHERE o.OrderStatus <> 'Cancelled';
GO

/* View 2: one row per customer (customers without purchases included) */
CREATE OR ALTER VIEW dbo.vw_CustomerSummary
AS
SELECT c.CustomerID,
       c.FirstName + ' ' + c.LastName AS CustomerName,
       c.City,
       COUNT(DISTINCT s.OrderID)      AS CompletedOrders,
       ISNULL(SUM(s.LineTotal), 0)    AS TotalSpend,
       MIN(s.OrderDate)               AS FirstOrderDate,
       MAX(s.OrderDate)               AS LastOrderDate
FROM dbo.Customers AS c
LEFT JOIN dbo.vw_SalesLineItems AS s ON s.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.FirstName, c.LastName, c.City;
GO

/* View 3: monthly revenue (views cannot contain ORDER BY; sort when you query) */
CREATE OR ALTER VIEW dbo.vw_MonthlySales
AS
SELECT CONVERT(CHAR(7), OrderDate, 120) AS SalesMonth,
       COUNT(DISTINCT OrderID)          AS Orders,
       SUM(Quantity)                    AS UnitsSold,
       SUM(LineTotal)                   AS Revenue
FROM dbo.vw_SalesLineItems
GROUP BY CONVERT(CHAR(7), OrderDate, 120);
GO

/* View 4: product performance (unsold products included with zeros) */
CREATE OR ALTER VIEW dbo.vw_ProductPerformance
AS
SELECT p.ProductID, p.ProductName, p.Category, p.UnitPrice, p.StockQuantity, p.IsActive,
       ISNULL(SUM(s.Quantity), 0)  AS UnitsSold,
       ISNULL(SUM(s.LineTotal), 0) AS Revenue
FROM dbo.Products AS p
LEFT JOIN dbo.vw_SalesLineItems AS s ON s.ProductID = p.ProductID
GROUP BY p.ProductID, p.ProductName, p.Category, p.UnitPrice, p.StockQuantity, p.IsActive;
GO

/* ---------- Using the views ---------- */
-- V1. Top 5 customers straight from the summary view
SELECT TOP (5) CustomerID, CustomerName, City, CompletedOrders, TotalSpend
FROM dbo.vw_CustomerSummary
ORDER BY TotalSpend DESC, CustomerID;

-- V2. Monthly trend (should match BQ2)
SELECT SalesMonth, Orders, UnitsSold, Revenue
FROM dbo.vw_MonthlySales
ORDER BY SalesMonth;

-- V3. Products with zero sales (should match BQ10)
SELECT ProductID, ProductName, Category, StockQuantity
FROM dbo.vw_ProductPerformance
WHERE UnitsSold = 0
ORDER BY ProductID;

-- V4. Revenue check: should equal TotalRevenue in BQ1
SELECT SUM(LineTotal) AS TotalRevenue FROM dbo.vw_SalesLineItems;
GO
