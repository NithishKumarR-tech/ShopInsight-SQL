/* =============================================================================
   File    : database/02_create_tables.sql
   Purpose : Create the four core tables with primary keys, foreign keys,
             UNIQUE, CHECK and DEFAULT constraints.
   Run after: 01_create_database.sql
   ============================================================================= */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE RetailSalesAnalytics;
GO

-- Drop in child-to-parent order so foreign keys do not block the drops
DROP TABLE IF EXISTS dbo.OrderDetails;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Customers;
GO

/* -----------------------------------------------------------------------------
   Customers: one row per registered customer
   ----------------------------------------------------------------------------- */
CREATE TABLE dbo.Customers
(
    CustomerID   INT            NOT NULL,
    FirstName    NVARCHAR(50)   NOT NULL,
    LastName     NVARCHAR(50)   NOT NULL,
    Email        NVARCHAR(100)  NOT NULL,
    Phone        VARCHAR(15)    NULL,
    City         NVARCHAR(50)   NOT NULL,
    State        NVARCHAR(50)   NOT NULL,
    SignupDate   DATE           NOT NULL,
    CONSTRAINT PK_Customers PRIMARY KEY (CustomerID),
    CONSTRAINT UQ_Customers_Email UNIQUE (Email),
    CONSTRAINT CK_Customers_Email CHECK (Email LIKE '%_@_%._%')
);
GO

/* -----------------------------------------------------------------------------
   Products: product catalogue with current list price and stock
   ----------------------------------------------------------------------------- */
CREATE TABLE dbo.Products
(
    ProductID      INT            NOT NULL,
    ProductName    NVARCHAR(100)  NOT NULL,
    Category       NVARCHAR(50)   NOT NULL,
    UnitPrice      DECIMAL(10,2)  NOT NULL,
    StockQuantity  INT            NOT NULL CONSTRAINT DF_Products_Stock DEFAULT (0),
    IsActive       BIT            NOT NULL CONSTRAINT DF_Products_IsActive DEFAULT (1),
    CONSTRAINT PK_Products PRIMARY KEY (ProductID),
    CONSTRAINT UQ_Products_Name UNIQUE (ProductName),
    CONSTRAINT CK_Products_UnitPrice CHECK (UnitPrice > 0),
    CONSTRAINT CK_Products_Stock CHECK (StockQuantity >= 0)
);
GO

/* -----------------------------------------------------------------------------
   Orders: order header (who ordered, when, status, how they paid)
   ----------------------------------------------------------------------------- */
CREATE TABLE dbo.Orders
(
    OrderID        INT          NOT NULL,
    CustomerID     INT          NOT NULL,
    OrderDate      DATE         NOT NULL,
    OrderStatus    VARCHAR(20)  NOT NULL CONSTRAINT DF_Orders_Status DEFAULT ('Delivered'),
    PaymentMethod  VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_Orders PRIMARY KEY (OrderID),
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerID)
        REFERENCES dbo.Customers (CustomerID),
    CONSTRAINT CK_Orders_Status CHECK (OrderStatus IN ('Delivered', 'Shipped', 'Cancelled')),
    CONSTRAINT CK_Orders_Payment CHECK (PaymentMethod IN
        ('UPI', 'Credit Card', 'Debit Card', 'Net Banking', 'Cash on Delivery'))
);
GO

/* -----------------------------------------------------------------------------
   OrderDetails: one row per product line inside an order.

   UnitPrice is stored on the line (price at the time of sale), so later
   catalogue price changes do not rewrite history.

   LineTotal is a PERSISTED computed column. It is the single revenue
   definition used by every query in this project:
       LineTotal = Quantity * UnitPrice * (1 - Discount), rounded to 2 decimals
   ----------------------------------------------------------------------------- */
CREATE TABLE dbo.OrderDetails
(
    OrderDetailID  INT           NOT NULL,
    OrderID        INT           NOT NULL,
    ProductID      INT           NOT NULL,
    Quantity       INT           NOT NULL,
    UnitPrice      DECIMAL(10,2) NOT NULL,
    Discount       DECIMAL(4,2)  NOT NULL CONSTRAINT DF_OrderDetails_Discount DEFAULT (0),
    LineTotal      AS CAST(Quantity * UnitPrice * (1 - Discount) AS DECIMAL(12,2)) PERSISTED,
    CONSTRAINT PK_OrderDetails PRIMARY KEY (OrderDetailID),
    CONSTRAINT FK_OrderDetails_Orders FOREIGN KEY (OrderID)
        REFERENCES dbo.Orders (OrderID),
    CONSTRAINT FK_OrderDetails_Products FOREIGN KEY (ProductID)
        REFERENCES dbo.Products (ProductID),
    CONSTRAINT UQ_OrderDetails_Order_Product UNIQUE (OrderID, ProductID),
    CONSTRAINT CK_OrderDetails_Quantity CHECK (Quantity > 0),
    CONSTRAINT CK_OrderDetails_UnitPrice CHECK (UnitPrice > 0),
    CONSTRAINT CK_OrderDetails_Discount CHECK (Discount >= 0 AND Discount <= 0.50)
);
GO

PRINT 'Tables Customers, Products, Orders, OrderDetails created.';
GO
