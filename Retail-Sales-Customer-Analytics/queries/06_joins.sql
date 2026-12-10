/* =============================================================================
   File    : queries/06_joins.sql
   Concepts: INNER JOIN, LEFT JOIN, RIGHT JOIN, CROSS JOIN, SELF JOIN,
             multi-table joins
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- 6.1 INNER JOIN: every order with the customer who placed it
SELECT o.OrderID, o.OrderDate,
       c.FirstName + ' ' + c.LastName AS CustomerName,
       c.City, o.OrderStatus, o.PaymentMethod
FROM dbo.Orders AS o
INNER JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
ORDER BY o.OrderDate, o.OrderID;

-- 6.2 Four-table join: full line-item view of each order
SELECT o.OrderID, o.OrderDate,
       c.FirstName + ' ' + c.LastName AS CustomerName,
       p.ProductName, p.Category,
       od.Quantity, od.UnitPrice, od.Discount, od.LineTotal, o.OrderStatus
FROM dbo.Orders AS o
INNER JOIN dbo.Customers    AS c  ON c.CustomerID = o.CustomerID
INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
INNER JOIN dbo.Products     AS p  ON p.ProductID  = od.ProductID
ORDER BY o.OrderID, od.OrderDetailID;

-- 6.3 LEFT JOIN: every customer with their total order count (zero included)
--     COUNT(o.OrderID) ignores NULLs, so customers without orders show 0.
SELECT c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
       COUNT(o.OrderID) AS TotalOrders
FROM dbo.Customers AS c
LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.FirstName, c.LastName
ORDER BY TotalOrders DESC, c.CustomerID;

-- 6.4 LEFT JOIN anti-join: customers who have never placed an order
SELECT c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
       c.City, c.SignupDate
FROM dbo.Customers AS c
LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
WHERE o.OrderID IS NULL
ORDER BY c.CustomerID;

-- 6.5 LEFT JOIN: units sold per product, including products with no sales.
--     The CASE keeps cancelled lines out of the total without losing the product row.
SELECT p.ProductID, p.ProductName,
       ISNULL(SUM(CASE WHEN o.OrderStatus <> 'Cancelled' THEN od.Quantity END), 0) AS UnitsSold
FROM dbo.Products AS p
LEFT JOIN dbo.OrderDetails AS od ON od.ProductID = p.ProductID
LEFT JOIN dbo.Orders       AS o  ON o.OrderID    = od.OrderID
GROUP BY p.ProductID, p.ProductName
ORDER BY UnitsSold DESC, p.ProductID;

-- 6.6 RIGHT JOIN: same result as 6.3 written from the other side
SELECT c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
       COUNT(o.OrderID) AS TotalOrders
FROM dbo.Orders AS o
RIGHT JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.FirstName, c.LastName
ORDER BY TotalOrders DESC, c.CustomerID;

-- 6.7 CROSS JOIN: City x Category revenue matrix, showing 0 where nothing sold
WITH Cities AS (SELECT DISTINCT City FROM dbo.Customers),
     Categories AS (SELECT DISTINCT Category FROM dbo.Products),
     Sales AS (
        SELECT c.City, p.Category, SUM(od.LineTotal) AS Revenue
        FROM dbo.Orders AS o
        INNER JOIN dbo.Customers    AS c  ON c.CustomerID = o.CustomerID
        INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
        INNER JOIN dbo.Products     AS p  ON p.ProductID  = od.ProductID
        WHERE o.OrderStatus <> 'Cancelled'
        GROUP BY c.City, p.Category
     )
SELECT ci.City, ca.Category, ISNULL(s.Revenue, 0) AS Revenue
FROM Cities AS ci
CROSS JOIN Categories AS ca
LEFT JOIN Sales AS s ON s.City = ci.City AND s.Category = ca.Category
ORDER BY ci.City, ca.Category;

-- 6.8 SELF JOIN: pairs of customers living in the same city
--     (useful for referral campaigns). "<" avoids duplicate and self pairs.
SELECT c1.City,
       c1.FirstName + ' ' + c1.LastName AS Customer1,
       c2.FirstName + ' ' + c2.LastName AS Customer2
FROM dbo.Customers AS c1
INNER JOIN dbo.Customers AS c2
        ON c2.City = c1.City
       AND c1.CustomerID < c2.CustomerID
ORDER BY c1.City, c1.CustomerID, c2.CustomerID;
GO
