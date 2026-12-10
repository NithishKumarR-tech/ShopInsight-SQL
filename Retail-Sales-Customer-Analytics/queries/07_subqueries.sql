/* =============================================================================
   File    : queries/07_subqueries.sql
   Concepts: scalar subqueries, IN / NOT IN, EXISTS / NOT EXISTS,
             derived tables, correlated subqueries
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- 7.1 Scalar subquery: products priced above the average catalogue price
SELECT ProductID, ProductName, UnitPrice
FROM dbo.Products
WHERE UnitPrice > (SELECT AVG(UnitPrice) FROM dbo.Products)
ORDER BY UnitPrice DESC;

-- 7.2 IN: customers who have at least one completed order
SELECT CustomerID, FirstName + ' ' + LastName AS CustomerName, City
FROM dbo.Customers
WHERE CustomerID IN (SELECT CustomerID FROM dbo.Orders WHERE OrderStatus <> 'Cancelled')
ORDER BY CustomerID;

-- 7.3 NOT EXISTS: customers with no orders at all
--     (NOT EXISTS is preferred over NOT IN because NOT IN breaks if the list has a NULL)
SELECT c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName, c.SignupDate
FROM dbo.Customers AS c
WHERE NOT EXISTS (SELECT 1 FROM dbo.Orders AS o WHERE o.CustomerID = c.CustomerID)
ORDER BY c.CustomerID;

-- 7.4 NOT EXISTS: products never sold in a completed order
SELECT p.ProductID, p.ProductName, p.Category, p.StockQuantity
FROM dbo.Products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Orders AS o ON o.OrderID = od.OrderID
    WHERE od.ProductID = p.ProductID
      AND o.OrderStatus <> 'Cancelled'
)
ORDER BY p.ProductID;

-- 7.5 Derived table: completed orders whose value is above the average order value
SELECT ot.OrderID, ot.OrderTotal
FROM (
    SELECT o.OrderID, SUM(od.LineTotal) AS OrderTotal
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.OrderID
) AS ot
WHERE ot.OrderTotal > (
    SELECT AVG(t.OrderTotal)
    FROM (
        SELECT SUM(od2.LineTotal) AS OrderTotal
        FROM dbo.Orders AS o2
        INNER JOIN dbo.OrderDetails AS od2 ON od2.OrderID = o2.OrderID
        WHERE o2.OrderStatus <> 'Cancelled'
        GROUP BY o2.OrderID
    ) AS t
)
ORDER BY ot.OrderTotal DESC;

-- 7.6 Correlated subquery: each customer's most recent order date (NULL = never ordered)
SELECT c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
       (SELECT MAX(o.OrderDate)
        FROM dbo.Orders AS o
        WHERE o.CustomerID = c.CustomerID) AS LastOrderDate
FROM dbo.Customers AS c
ORDER BY LastOrderDate DESC, c.CustomerID;

-- 7.7 Correlated subquery: most expensive product in each category
SELECT p.Category, p.ProductName, p.UnitPrice
FROM dbo.Products AS p
WHERE p.UnitPrice = (SELECT MAX(p2.UnitPrice)
                     FROM dbo.Products AS p2
                     WHERE p2.Category = p.Category)
ORDER BY p.Category;

-- 7.8 Subquery in HAVING: customers who spent more than the average customer
SELECT o.CustomerID, SUM(od.LineTotal) AS TotalSpend
FROM dbo.Orders AS o
INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY o.CustomerID
HAVING SUM(od.LineTotal) > (
    SELECT AVG(cs.Spend)
    FROM (
        SELECT o3.CustomerID, SUM(od3.LineTotal) AS Spend
        FROM dbo.Orders AS o3
        INNER JOIN dbo.OrderDetails AS od3 ON od3.OrderID = o3.OrderID
        WHERE o3.OrderStatus <> 'Cancelled'
        GROUP BY o3.CustomerID
    ) AS cs
)
ORDER BY TotalSpend DESC;
GO
