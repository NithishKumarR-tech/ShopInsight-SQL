/* =============================================================================
   File    : queries/10_business_analysis.sql
   Purpose : 18 business questions answered with SQL.
   Revenue definition (same everywhere):
       Revenue = SUM(OrderDetails.LineTotal)
       LineTotal = Quantity * UnitPrice * (1 - Discount)
       Only orders with OrderStatus <> 'Cancelled' (Delivered + Shipped) count.
   ============================================================================= */
USE RetailSalesAnalytics;
GO

/* BQ1. KPI summary: what did the business sell in 2025? */
SELECT COUNT(DISTINCT o.OrderID)                                     AS CompletedOrders,
       COUNT(DISTINCT o.CustomerID)                                  AS PayingCustomers,
       SUM(od.Quantity)                                              AS UnitsSold,
       SUM(od.LineTotal)                                             AS TotalRevenue,
       CAST(SUM(od.LineTotal) / COUNT(DISTINCT o.OrderID) AS DECIMAL(12,2)) AS AvgOrderValue
FROM dbo.Orders AS o
INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled';

/* BQ2. Monthly sales trend */
SELECT CONVERT(CHAR(7), o.OrderDate, 120) AS SalesMonth,
       COUNT(DISTINCT o.OrderID)          AS Orders,
       SUM(od.Quantity)                   AS UnitsSold,
       SUM(od.LineTotal)                  AS Revenue
FROM dbo.Orders AS o
INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY CONVERT(CHAR(7), o.OrderDate, 120)
ORDER BY SalesMonth;

/* BQ3. Quarterly revenue */
SELECT DATEPART(QUARTER, o.OrderDate) AS QuarterNo,
       'Q' + CAST(DATEPART(QUARTER, o.OrderDate) AS VARCHAR(1)) + '-2025' AS QuarterLabel,
       SUM(od.LineTotal) AS Revenue
FROM dbo.Orders AS o
INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY DATEPART(QUARTER, o.OrderDate)
ORDER BY QuarterNo;

/* BQ4. Top 5 customers by revenue */
SELECT TOP (5)
       c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName, c.City,
       COUNT(DISTINCT o.OrderID) AS CompletedOrders,
       SUM(od.LineTotal)         AS TotalSpend
FROM dbo.Customers AS c
INNER JOIN dbo.Orders       AS o  ON o.CustomerID = c.CustomerID
INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY c.CustomerID, c.FirstName, c.LastName, c.City
ORDER BY TotalSpend DESC, c.CustomerID;

/* BQ5. Top 5 best-selling products by units (revenue shown for context) */
SELECT TOP (5)
       p.ProductID, p.ProductName, p.Category,
       SUM(od.Quantity)  AS UnitsSold,
       SUM(od.LineTotal) AS Revenue
FROM dbo.Products AS p
INNER JOIN dbo.OrderDetails AS od ON od.ProductID = p.ProductID
INNER JOIN dbo.Orders       AS o  ON o.OrderID    = od.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY p.ProductID, p.ProductName, p.Category
ORDER BY UnitsSold DESC, Revenue DESC;

/* BQ6. Revenue by category */
SELECT p.Category,
       SUM(od.Quantity)  AS UnitsSold,
       SUM(od.LineTotal) AS Revenue
FROM dbo.Products AS p
INNER JOIN dbo.OrderDetails AS od ON od.ProductID = p.ProductID
INNER JOIN dbo.Orders       AS o  ON o.OrderID    = od.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY p.Category
ORDER BY Revenue DESC;

/* BQ7. City-wise sales */
SELECT c.City,
       COUNT(DISTINCT c.CustomerID) AS BuyingCustomers,
       COUNT(DISTINCT o.OrderID)    AS CompletedOrders,
       SUM(od.LineTotal)            AS Revenue
FROM dbo.Customers AS c
INNER JOIN dbo.Orders       AS o  ON o.CustomerID = c.CustomerID
INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY c.City
ORDER BY Revenue DESC;

/* BQ8. Average order value (AOV) = total revenue / number of completed orders */
WITH OrderTotals AS (
    SELECT o.OrderID, SUM(od.LineTotal) AS OrderTotal
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.OrderID
)
SELECT COUNT(*)                                AS CompletedOrders,
       CAST(AVG(OrderTotal) AS DECIMAL(12,2))  AS AvgOrderValue,
       MIN(OrderTotal)                         AS SmallestOrder,
       MAX(OrderTotal)                         AS LargestOrder
FROM OrderTotals;

/* BQ9. Customers with no orders (re-engagement / welcome campaign list) */
SELECT c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
       c.Email, c.City, c.SignupDate
FROM dbo.Customers AS c
WHERE NOT EXISTS (SELECT 1 FROM dbo.Orders AS o WHERE o.CustomerID = c.CustomerID)
ORDER BY c.CustomerID;

/* BQ10. Products never sold in a completed order (dead stock) */
SELECT p.ProductID, p.ProductName, p.Category, p.UnitPrice, p.StockQuantity,
       CAST(p.UnitPrice * p.StockQuantity AS DECIMAL(12,2)) AS StockValue
FROM dbo.Products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Orders AS o ON o.OrderID = od.OrderID
    WHERE od.ProductID = p.ProductID AND o.OrderStatus <> 'Cancelled'
)
ORDER BY p.ProductID;

/* BQ11. Top 3 customers per city.
         ROW_NUMBER returns exactly 3 per city (ties broken by CustomerID).
         Cities with fewer than 3 buyers return all their buyers. */
WITH CustomerCitySpend AS (
    SELECT c.City, c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
           SUM(od.LineTotal) AS TotalSpend
    FROM dbo.Customers AS c
    INNER JOIN dbo.Orders       AS o  ON o.CustomerID = c.CustomerID
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY c.City, c.CustomerID, c.FirstName, c.LastName
),
Ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY City
                                 ORDER BY TotalSpend DESC, CustomerID) AS CityRank
    FROM CustomerCitySpend
)
SELECT City, CityRank, CustomerID, CustomerName, TotalSpend
FROM Ranked
WHERE CityRank <= 3
ORDER BY City, CityRank;

/* BQ12. Cancellation rate overall and by payment method */
SELECT 'All methods' AS PaymentMethod,
       COUNT(*) AS TotalOrders,
       SUM(CASE WHEN OrderStatus = 'Cancelled' THEN 1 ELSE 0 END) AS CancelledOrders,
       CAST(100.0 * SUM(CASE WHEN OrderStatus = 'Cancelled' THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS CancellationRatePct
FROM dbo.Orders
UNION ALL
SELECT PaymentMethod,
       COUNT(*),
       SUM(CASE WHEN OrderStatus = 'Cancelled' THEN 1 ELSE 0 END),
       CAST(100.0 * SUM(CASE WHEN OrderStatus = 'Cancelled' THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2))
FROM dbo.Orders
GROUP BY PaymentMethod;

/* BQ13. Repeat vs one-time buyers */
WITH BuyerOrders AS (
    SELECT CustomerID, COUNT(*) AS CompletedOrders
    FROM dbo.Orders
    WHERE OrderStatus <> 'Cancelled'
    GROUP BY CustomerID
)
SELECT CASE WHEN CompletedOrders = 1 THEN 'One-time buyer' ELSE 'Repeat buyer' END AS BuyerType,
       COUNT(*) AS Customers,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS PctOfBuyers
FROM BuyerOrders
GROUP BY CASE WHEN CompletedOrders = 1 THEN 'One-time buyer' ELSE 'Repeat buyer' END
ORDER BY Customers DESC;

/* BQ14. Discount impact by category: gross sales vs discount given vs net revenue */
SELECT p.Category,
       SUM(od.Quantity * od.UnitPrice)                     AS GrossSales,
       SUM(od.Quantity * od.UnitPrice) - SUM(od.LineTotal) AS DiscountGiven,
       SUM(od.LineTotal)                                   AS NetRevenue,
       CAST(100.0 * (SUM(od.Quantity * od.UnitPrice) - SUM(od.LineTotal))
            / SUM(od.Quantity * od.UnitPrice) AS DECIMAL(5,2)) AS DiscountPct
FROM dbo.Products AS p
INNER JOIN dbo.OrderDetails AS od ON od.ProductID = p.ProductID
INNER JOIN dbo.Orders       AS o  ON o.OrderID    = od.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY p.Category
ORDER BY DiscountGiven DESC;

/* BQ15. Payment method preference (share of completed orders and revenue) */
WITH PaymentStats AS (
    SELECT o.PaymentMethod,
           COUNT(DISTINCT o.OrderID) AS CompletedOrders,
           SUM(od.LineTotal)         AS Revenue
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.PaymentMethod
)
SELECT PaymentMethod, CompletedOrders, Revenue,
       CAST(100.0 * Revenue / SUM(Revenue) OVER () AS DECIMAL(5,2)) AS RevenueSharePct
FROM PaymentStats
ORDER BY Revenue DESC;

/* BQ16. Average gap (days) between orders for repeat buyers (LAG) */
WITH CustomerOrders AS (
    SELECT CustomerID, OrderDate,
           LAG(OrderDate) OVER (PARTITION BY CustomerID ORDER BY OrderDate, OrderID) AS PrevOrderDate
    FROM dbo.Orders
    WHERE OrderStatus <> 'Cancelled'
)
SELECT CustomerID,
       COUNT(*) + 1                                              AS CompletedOrders,
       AVG(CAST(DATEDIFF(DAY, PrevOrderDate, OrderDate) AS DECIMAL(8,2))) AS AvgDaysBetweenOrders
FROM CustomerOrders
WHERE PrevOrderDate IS NOT NULL
GROUP BY CustomerID
ORDER BY AvgDaysBetweenOrders, CustomerID;

/* BQ17. Restock alert: products that sold well (>= 5 units) but have < 30 in stock */
SELECT p.ProductID, p.ProductName, p.StockQuantity,
       SUM(od.Quantity) AS UnitsSold2025
FROM dbo.Products AS p
INNER JOIN dbo.OrderDetails AS od ON od.ProductID = p.ProductID
INNER JOIN dbo.Orders       AS o  ON o.OrderID    = od.OrderID
WHERE o.OrderStatus <> 'Cancelled'
  AND p.IsActive = 1
GROUP BY p.ProductID, p.ProductName, p.StockQuantity
HAVING SUM(od.Quantity) >= 5 AND p.StockQuantity < 30
ORDER BY p.StockQuantity;

/* BQ18. Revenue by day of week (helps plan promotions).
         DATENAME output follows the session language (English by default). */
SELECT DATENAME(WEEKDAY, o.OrderDate) AS DayOfWeek,
       COUNT(DISTINCT o.OrderID)      AS CompletedOrders,
       SUM(od.LineTotal)              AS Revenue
FROM dbo.Orders AS o
INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY DATENAME(WEEKDAY, o.OrderDate)
ORDER BY Revenue DESC;
GO
