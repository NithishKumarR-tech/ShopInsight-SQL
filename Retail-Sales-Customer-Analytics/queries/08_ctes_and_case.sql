/* =============================================================================
   File    : queries/08_ctes_and_case.sql
   Concepts: Common Table Expressions (single and multiple), CASE expressions,
             conditional aggregation
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- 8.1 Customer value segmentation.
--     The CTE calculates spend once; the outer query labels each customer.
--     Cancelled orders are excluded inside the LEFT JOIN condition so that
--     customers with no completed orders still appear (as 'No Purchases').
WITH CustomerSpend AS (
    SELECT c.CustomerID,
           c.FirstName + ' ' + c.LastName AS CustomerName,
           c.City,
           COUNT(DISTINCT o.OrderID)  AS CompletedOrders,
           ISNULL(SUM(od.LineTotal), 0) AS TotalSpend
    FROM dbo.Customers AS c
    LEFT JOIN dbo.Orders AS o
           ON o.CustomerID = c.CustomerID
          AND o.OrderStatus <> 'Cancelled'
    LEFT JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    GROUP BY c.CustomerID, c.FirstName, c.LastName, c.City
)
SELECT CustomerID, CustomerName, City, CompletedOrders, TotalSpend,
       CASE
           WHEN TotalSpend >= 15000 THEN 'High Value'
           WHEN TotalSpend >= 7000  THEN 'Medium Value'
           WHEN TotalSpend > 0      THEN 'Low Value'
           ELSE 'No Purchases'
       END AS CustomerSegment
FROM CustomerSpend
ORDER BY TotalSpend DESC, CustomerID;

-- 8.2 Segment summary: how many customers and how much revenue per segment
WITH CustomerSpend AS (
    SELECT c.CustomerID, ISNULL(SUM(od.LineTotal), 0) AS TotalSpend
    FROM dbo.Customers AS c
    LEFT JOIN dbo.Orders AS o
           ON o.CustomerID = c.CustomerID
          AND o.OrderStatus <> 'Cancelled'
    LEFT JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    GROUP BY c.CustomerID
),
Segmented AS (
    SELECT CustomerID, TotalSpend,
           CASE
               WHEN TotalSpend >= 15000 THEN 'High Value'
               WHEN TotalSpend >= 7000  THEN 'Medium Value'
               WHEN TotalSpend > 0      THEN 'Low Value'
               ELSE 'No Purchases'
           END AS CustomerSegment
    FROM CustomerSpend
)
SELECT CustomerSegment,
       COUNT(*)        AS Customers,
       SUM(TotalSpend) AS SegmentRevenue
FROM Segmented
GROUP BY CustomerSegment
ORDER BY SegmentRevenue DESC;

-- 8.3 Product price bands with CASE
SELECT ProductID, ProductName, UnitPrice,
       CASE
           WHEN UnitPrice < 1000 THEN 'Budget (< 1,000)'
           WHEN UnitPrice < 3000 THEN 'Mid-range (1,000 - 2,999)'
           ELSE 'Premium (3,000+)'
       END AS PriceBand
FROM dbo.Products
ORDER BY UnitPrice;

-- 8.4 Multiple CTEs: each category's share of total completed revenue
WITH CategoryRevenue AS (
    SELECT p.Category, SUM(od.LineTotal) AS Revenue
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Orders   AS o ON o.OrderID   = od.OrderID
    INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY p.Category
),
GrandTotal AS (
    SELECT SUM(Revenue) AS TotalRevenue FROM CategoryRevenue
)
SELECT cr.Category, cr.Revenue,
       CAST(100.0 * cr.Revenue / gt.TotalRevenue AS DECIMAL(5,2)) AS RevenueSharePct
FROM CategoryRevenue AS cr
CROSS JOIN GrandTotal AS gt
ORDER BY cr.Revenue DESC;

-- 8.5 Conditional aggregation: order status breakdown per city (pivot with CASE)
SELECT c.City,
       COUNT(*)                                                    AS TotalOrders,
       SUM(CASE WHEN o.OrderStatus = 'Delivered' THEN 1 ELSE 0 END) AS Delivered,
       SUM(CASE WHEN o.OrderStatus = 'Shipped'   THEN 1 ELSE 0 END) AS Shipped,
       SUM(CASE WHEN o.OrderStatus = 'Cancelled' THEN 1 ELSE 0 END) AS Cancelled
FROM dbo.Orders AS o
INNER JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
GROUP BY c.City
ORDER BY TotalOrders DESC, c.City;

-- 8.6 Customer activity status as of 31-Dec-2025 (the end of the sample data).
--     A fixed date keeps results reproducible; in production use GETDATE().
DECLARE @AsOfDate DATE = '2025-12-31';

WITH LastPurchase AS (
    SELECT c.CustomerID,
           c.FirstName + ' ' + c.LastName AS CustomerName,
           MAX(o.OrderDate) AS LastOrderDate
    FROM dbo.Customers AS c
    LEFT JOIN dbo.Orders AS o
           ON o.CustomerID = c.CustomerID
          AND o.OrderStatus <> 'Cancelled'
    GROUP BY c.CustomerID, c.FirstName, c.LastName
)
SELECT CustomerID, CustomerName, LastOrderDate,
       DATEDIFF(DAY, LastOrderDate, @AsOfDate) AS DaysSinceLastOrder,
       CASE
           WHEN LastOrderDate IS NULL                              THEN 'Never Purchased'
           WHEN DATEDIFF(DAY, LastOrderDate, @AsOfDate) <= 90      THEN 'Active'
           WHEN DATEDIFF(DAY, LastOrderDate, @AsOfDate) <= 180     THEN 'At Risk'
           ELSE 'Lapsed'
       END AS ActivityStatus
FROM LastPurchase
ORDER BY DaysSinceLastOrder, CustomerID;

-- 8.7 Basket size label for each completed order
WITH OrderSize AS (
    SELECT o.OrderID, COUNT(*) AS LineItems, SUM(od.Quantity) AS Units,
           SUM(od.LineTotal) AS OrderTotal
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.OrderID
)
SELECT OrderID, LineItems, Units, OrderTotal,
       CASE
           WHEN LineItems = 1 THEN 'Single-item'
           WHEN LineItems <= 2 THEN 'Small basket'
           ELSE 'Large basket'
       END AS BasketType
FROM OrderSize
ORDER BY OrderID;
GO
