/* =============================================================================
   File    : indexes/12_indexes.sql
   Purpose : Non-clustered indexes for the most common filters and joins.

   Already indexed automatically:
     - Every PRIMARY KEY creates a clustered index.
     - UNIQUE constraints create indexes: Customers(Email), Products(ProductName)
       and OrderDetails(OrderID, ProductID). The last one already supports
       joins on OrderDetails.OrderID, so no extra index is added for it.
   SQL Server does NOT index foreign key columns automatically, so
   Orders.CustomerID and OrderDetails.ProductID are indexed below.

   With only ~200 rows the optimizer may still choose table scans; these
   indexes show the design you would use as data grows.
   ============================================================================= */
USE RetailSalesAnalytics;
GO

-- Joins from Customers to Orders, and per-customer history
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders;
CREATE NONCLUSTERED INDEX IX_Orders_CustomerID
    ON dbo.Orders (CustomerID)
    INCLUDE (OrderDate, OrderStatus);

-- Date-range reports (monthly / quarterly trends)
DROP INDEX IF EXISTS IX_Orders_OrderDate ON dbo.Orders;
CREATE NONCLUSTERED INDEX IX_Orders_OrderDate
    ON dbo.Orders (OrderDate)
    INCLUDE (CustomerID, OrderStatus, PaymentMethod);

-- Product-level sales analysis (best sellers, never-sold check)
DROP INDEX IF EXISTS IX_OrderDetails_ProductID ON dbo.OrderDetails;
CREATE NONCLUSTERED INDEX IX_OrderDetails_ProductID
    ON dbo.OrderDetails (ProductID)
    INCLUDE (OrderID, Quantity, UnitPrice, Discount);

-- City-wise reporting
DROP INDEX IF EXISTS IX_Customers_City ON dbo.Customers;
CREATE NONCLUSTERED INDEX IX_Customers_City
    ON dbo.Customers (City);

-- Category-level reporting
DROP INDEX IF EXISTS IX_Products_Category ON dbo.Products;
CREATE NONCLUSTERED INDEX IX_Products_Category
    ON dbo.Products (Category)
    INCLUDE (ProductName, UnitPrice);
GO

-- List all indexes on the four tables
SELECT t.name AS TableName, i.name AS IndexName, i.type_desc AS IndexType,
       i.is_unique AS IsUnique, i.is_primary_key AS IsPrimaryKey
FROM sys.indexes AS i
INNER JOIN sys.tables AS t ON t.object_id = i.object_id
WHERE t.name IN ('Customers', 'Products', 'Orders', 'OrderDetails')
  AND i.name IS NOT NULL
ORDER BY t.name, i.name;
GO
