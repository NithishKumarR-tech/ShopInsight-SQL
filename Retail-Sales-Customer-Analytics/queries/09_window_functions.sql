/* =============================================================================
   File    : queries/09_window_functions.sql
   Concepts: ROW_NUMBER, RANK, DENSE_RANK, NTILE, PARTITION BY,
             running totals (SUM OVER), LAG, percentage of total
   Window functions calculate across related rows WITHOUT collapsing them
   the way GROUP BY does.
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- 9.1 ROW_NUMBER + PARTITION BY: sequence number of each order per customer
SELECT o.CustomerID, o.OrderID, o.OrderDate, o.OrderStatus,
       ROW_NUMBER() OVER (PARTITION BY o.CustomerID
                          ORDER BY o.OrderDate, o.OrderID) AS OrderSequence
FROM dbo.Orders AS o
ORDER BY o.CustomerID, OrderSequence;

-- 9.2 ROW_NUMBER vs RANK vs DENSE_RANK on units sold.
--     Ties show the difference:
--       ROW_NUMBER -> always unique (1,2,3,4)
--       RANK       -> gaps after ties (1,2,2,4)
--       DENSE_RANK -> no gaps (1,2,2,3)
WITH ProductUnits AS (
    SELECT p.ProductID, p.ProductName, SUM(od.Quantity) AS UnitsSold
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Orders   AS o ON o.OrderID   = od.OrderID
    INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY p.ProductID, p.ProductName
)
SELECT ProductID, ProductName, UnitsSold,
       ROW_NUMBER() OVER (ORDER BY UnitsSold DESC, ProductID) AS RowNum,
       RANK()       OVER (ORDER BY UnitsSold DESC)            AS RankNo,
       DENSE_RANK() OVER (ORDER BY UnitsSold DESC)            AS DenseRankNo
FROM ProductUnits
ORDER BY RowNum;

-- 9.3 DENSE_RANK + PARTITION BY: product revenue rank inside each category
WITH ProductRevenue AS (
    SELECT p.Category, p.ProductName, SUM(od.LineTotal) AS Revenue
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Orders   AS o ON o.OrderID   = od.OrderID
    INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY p.Category, p.ProductName
)
SELECT Category, ProductName, Revenue,
       DENSE_RANK() OVER (PARTITION BY Category ORDER BY Revenue DESC) AS RankInCategory
FROM ProductRevenue
ORDER BY Category, RankInCategory;

-- 9.4 Running total of monthly revenue + month-over-month change (LAG)
WITH MonthlyRevenue AS (
    SELECT CONVERT(CHAR(7), o.OrderDate, 120) AS SalesMonth,   -- 'yyyy-mm'
           SUM(od.LineTotal)                  AS Revenue
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY CONVERT(CHAR(7), o.OrderDate, 120)
)
SELECT SalesMonth, Revenue,
       SUM(Revenue) OVER (ORDER BY SalesMonth
                          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS RunningTotal,
       LAG(Revenue) OVER (ORDER BY SalesMonth) AS PrevMonthRevenue,
       CAST(100.0 * (Revenue - LAG(Revenue) OVER (ORDER BY SalesMonth))
            / NULLIF(LAG(Revenue) OVER (ORDER BY SalesMonth), 0) AS DECIMAL(8,2)) AS MoMChangePct
FROM MonthlyRevenue
ORDER BY SalesMonth;

-- 9.5 Running total of spend per customer (cumulative lifetime value over time)
WITH OrderTotals AS (
    SELECT o.CustomerID, o.OrderID, o.OrderDate, SUM(od.LineTotal) AS OrderTotal
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.CustomerID, o.OrderID, o.OrderDate
)
SELECT CustomerID, OrderID, OrderDate, OrderTotal,
       SUM(OrderTotal) OVER (PARTITION BY CustomerID
                             ORDER BY OrderDate, OrderID
                             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeSpend
FROM OrderTotals
ORDER BY CustomerID, OrderDate, OrderID;

-- 9.6 Each product's share of its category revenue (SUM OVER PARTITION BY)
WITH ProductRevenue AS (
    SELECT p.Category, p.ProductName, SUM(od.LineTotal) AS Revenue
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Orders   AS o ON o.OrderID   = od.OrderID
    INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY p.Category, p.ProductName
)
SELECT Category, ProductName, Revenue,
       SUM(Revenue) OVER (PARTITION BY Category) AS CategoryRevenue,
       CAST(100.0 * Revenue / SUM(Revenue) OVER (PARTITION BY Category) AS DECIMAL(5,2)) AS PctOfCategory
FROM ProductRevenue
ORDER BY Category, Revenue DESC;

-- 9.7 First completed purchase of every customer (ROW_NUMBER = 1 pattern)
WITH Ordered AS (
    SELECT o.CustomerID, o.OrderID, o.OrderDate,
           ROW_NUMBER() OVER (PARTITION BY o.CustomerID
                              ORDER BY o.OrderDate, o.OrderID) AS rn
    FROM dbo.Orders AS o
    WHERE o.OrderStatus <> 'Cancelled'
)
SELECT CustomerID, OrderID AS FirstOrderID, OrderDate AS FirstOrderDate
FROM Ordered
WHERE rn = 1
ORDER BY FirstOrderDate, CustomerID;

-- 9.8 NTILE(4): split buying customers into spend quartiles (1 = top 25%)
WITH CustomerSpend AS (
    SELECT o.CustomerID, SUM(od.LineTotal) AS TotalSpend
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.CustomerID
)
SELECT CustomerID, TotalSpend,
       NTILE(4) OVER (ORDER BY TotalSpend DESC) AS SpendQuartile
FROM CustomerSpend
ORDER BY TotalSpend DESC;
GO
