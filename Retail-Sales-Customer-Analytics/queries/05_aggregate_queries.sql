/* =============================================================================
   File    : queries/05_aggregate_queries.sql
   Concepts: COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- 5.1 Order volume overview
SELECT COUNT(*)                   AS TotalOrders,
       COUNT(DISTINCT CustomerID) AS CustomersWhoOrdered,
       MIN(OrderDate)             AS FirstOrderDate,
       MAX(OrderDate)             AS LastOrderDate
FROM dbo.Orders;

-- 5.2 Number of orders in each status
SELECT OrderStatus, COUNT(*) AS OrderCount
FROM dbo.Orders
GROUP BY OrderStatus
ORDER BY OrderCount DESC;

-- 5.3 Total revenue from completed (non-cancelled) orders
SELECT SUM(od.LineTotal) AS TotalRevenue
FROM dbo.OrderDetails AS od
INNER JOIN dbo.Orders AS o ON o.OrderID = od.OrderID
WHERE o.OrderStatus <> 'Cancelled';

-- 5.4 Catalogue price statistics per category
SELECT Category,
       COUNT(*)                              AS ProductCount,
       MIN(UnitPrice)                        AS MinPrice,
       MAX(UnitPrice)                        AS MaxPrice,
       CAST(AVG(UnitPrice) AS DECIMAL(10,2)) AS AvgPrice
FROM dbo.Products
GROUP BY Category
ORDER BY AvgPrice DESC;

-- 5.5 Products that sold at least 5 units in completed orders (HAVING filters groups)
SELECT od.ProductID, SUM(od.Quantity) AS UnitsSold
FROM dbo.OrderDetails AS od
INNER JOIN dbo.Orders AS o ON o.OrderID = od.OrderID
WHERE o.OrderStatus <> 'Cancelled'      -- WHERE filters rows before grouping
GROUP BY od.ProductID
HAVING SUM(od.Quantity) >= 5            -- HAVING filters after grouping
ORDER BY UnitsSold DESC, od.ProductID;

-- 5.6 Cities with at least 4 registered customers
SELECT City, COUNT(*) AS CustomerCount
FROM dbo.Customers
GROUP BY City
HAVING COUNT(*) >= 4
ORDER BY CustomerCount DESC, City;

-- 5.7 Completed revenue and order count per payment method
SELECT o.PaymentMethod,
       COUNT(DISTINCT o.OrderID) AS CompletedOrders,
       SUM(od.LineTotal)         AS Revenue
FROM dbo.Orders AS o
INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY o.PaymentMethod
ORDER BY Revenue DESC;

-- 5.8 Customers with more than 2 completed orders
SELECT CustomerID, COUNT(*) AS CompletedOrders
FROM dbo.Orders
WHERE OrderStatus <> 'Cancelled'
GROUP BY CustomerID
HAVING COUNT(*) > 2
ORDER BY CompletedOrders DESC, CustomerID;
GO
