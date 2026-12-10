/* #############################################################################
   RETAIL SALES AND CUSTOMER ANALYTICS USING SQL
   Consolidated script: database, tables, sample data, analytical queries,
   views and indexes, in execution order.

   Platform : Microsoft SQL Server 2016+ (T-SQL) - run in SSMS with F5.
   Author   : Nithish Kumar R (personal portfolio project)
   WARNING  : Drops and recreates the RetailSalesAnalytics database.
   Status   : Not yet executed on SQL Server - see
              documentation/validation_notes.md for the validation checklist.

   Contents
     01 Create database          07 Subqueries
     02 Create tables            08 CTEs and CASE
     03 Insert sample data       09 Window functions
     04 Basic queries            10 Business analysis (18 questions)
     05 Aggregate queries        11 Views
     06 Joins                    12 Indexes
   ############################################################################# */



/* =========================  BEGIN database/01_create_database.sql  ========================= */

/* =============================================================================
   Project : Retail Sales and Customer Analytics using SQL
   File    : database/01_create_database.sql
   Purpose : Create a fresh RetailSalesAnalytics database.
   Target  : Microsoft SQL Server 2016 or later (T-SQL), run in SSMS.
   WARNING : If a database named RetailSalesAnalytics already exists it is
             DROPPED and recreated. Do not run this against a database you
             want to keep.
   ============================================================================= */
USE master;
GO

IF DB_ID(N'RetailSalesAnalytics') IS NOT NULL
BEGIN
    -- Disconnect any open sessions so the drop does not fail
    ALTER DATABASE RetailSalesAnalytics SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RetailSalesAnalytics;
END
GO

CREATE DATABASE RetailSalesAnalytics;
GO

USE RetailSalesAnalytics;
GO

PRINT 'Database RetailSalesAnalytics created.';
GO


/* =========================  BEGIN database/02_create_tables.sql  ========================= */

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


/* =========================  BEGIN database/03_insert_sample_data.sql  ========================= */

/* =============================================================================
   File    : database/03_insert_sample_data.sql
   Purpose : Load realistic SYNTHETIC sample data (fictional people, example.com
             e-mails, made-up phone numbers). Calendar year 2025 orders.
   Rows    : Customers 30 | Products 24 | Orders 50 | OrderDetails 110
   Notes   : - Customers 28, 29, 30 signed up recently and have NO orders.
             - Products 15 (Winter Jacket) and 21 (Cricket Bat) were NEVER sold.
             - 5 orders are 'Cancelled'; they stay in the data but are excluded
               from every revenue calculation.
   Run after: 02_create_tables.sql
   ============================================================================= */
USE RetailSalesAnalytics;
GO
SET NOCOUNT ON;
GO

-- Clear existing rows (child tables first) so the script can be re-run
DELETE FROM dbo.OrderDetails;
DELETE FROM dbo.Orders;
DELETE FROM dbo.Products;
DELETE FROM dbo.Customers;
GO

/* ---------------- Customers (30) ---------------- */
INSERT INTO dbo.Customers (CustomerID, FirstName, LastName, Email, Phone, City, State, SignupDate)
VALUES
    (1, N'Arjun', N'Ramesh', N'arjun.ramesh@example.com', '9260181590', N'Chennai', N'Tamil Nadu', '2024-06-18'),
    (2, N'Priya', N'Sundaram', N'priya.sundaram@example.com', '9301661318', N'Chennai', N'Tamil Nadu', '2024-09-20'),
    (3, N'Karthik', N'Venkatesh', N'karthik.venkatesh@example.com', '9091390996', N'Chennai', N'Tamil Nadu', '2024-08-09'),
    (4, N'Divya', N'Krishnan', N'divya.krishnan@example.com', '9308246281', N'Chennai', N'Tamil Nadu', '2024-01-30'),
    (5, N'Sanjay', N'Murugan', N'sanjay.murugan@example.com', '9482199351', N'Chennai', N'Tamil Nadu', '2024-10-23'),
    (6, N'Lakshmi', N'Narayanan', N'lakshmi.narayanan@example.com', '9190937865', N'Chennai', N'Tamil Nadu', '2024-10-11'),
    (7, N'Rahul', N'Sharma', N'rahul.sharma@example.com', '9975432319', N'Bengaluru', N'Karnataka', '2024-08-30'),
    (8, N'Ananya', N'Rao', N'ananya.rao@example.com', '9875749118', N'Bengaluru', N'Karnataka', '2024-06-06'),
    (9, N'Vikram', N'Hegde', N'vikram.hegde@example.com', '9252760189', N'Bengaluru', N'Karnataka', '2024-08-06'),
    (10, N'Sneha', N'Gowda', N'sneha.gowda@example.com', '9559797114', N'Bengaluru', N'Karnataka', '2024-06-13'),
    (11, N'Rohan', N'Shetty', N'rohan.shetty@example.com', '9104974650', N'Bengaluru', N'Karnataka', '2024-09-03'),
    (12, N'Aditya', N'Patil', N'aditya.patil@example.com', '9529170342', N'Mumbai', N'Maharashtra', '2024-08-28'),
    (13, N'Pooja', N'Desai', N'pooja.desai@example.com', '9667127684', N'Mumbai', N'Maharashtra', '2024-05-10'),
    (14, N'Nikhil', N'Joshi', N'nikhil.joshi@example.com', '9684656321', N'Mumbai', N'Maharashtra', '2024-03-15'),
    (15, N'Meera', N'Kulkarni', N'meera.kulkarni@example.com', '9233079244', N'Mumbai', N'Maharashtra', '2024-04-04'),
    (16, N'Farhan', N'Shaikh', N'farhan.shaikh@example.com', '9268599528', N'Mumbai', N'Maharashtra', '2024-01-07'),
    (17, N'Amit', N'Verma', N'amit.verma@example.com', '9078666617', N'Delhi', N'Delhi', '2024-11-16'),
    (18, N'Neha', N'Gupta', N'neha.gupta@example.com', '9603137215', N'Delhi', N'Delhi', '2024-11-24'),
    (19, N'Rohit', N'Malhotra', N'rohit.malhotra@example.com', '9010928159', N'Delhi', N'Delhi', '2024-11-07'),
    (20, N'Kavya', N'Reddy', N'kavya.reddy@example.com', '9139624595', N'Hyderabad', N'Telangana', '2024-01-18'),
    (21, N'Suresh', N'Naidu', N'suresh.naidu@example.com', '9117777412', N'Hyderabad', N'Telangana', '2024-09-03'),
    (22, N'Harini', N'Varma', N'harini.varma@example.com', '9547280385', N'Hyderabad', N'Telangana', '2024-02-26'),
    (23, N'Tejas', N'Kale', N'tejas.kale@example.com', '9808414852', N'Pune', N'Maharashtra', '2024-03-20'),
    (24, N'Shruti', N'Deshpande', N'shruti.deshpande@example.com', '9388853933', N'Pune', N'Maharashtra', '2024-07-05'),
    (25, N'Arnav', N'Banerjee', N'arnav.banerjee@example.com', '9338750047', N'Kolkata', N'West Bengal', '2024-07-28'),
    (26, N'Riya', N'Chatterjee', N'riya.chatterjee@example.com', '9395755131', N'Kolkata', N'West Bengal', '2024-05-16'),
    (27, N'Sourav', N'Das', N'sourav.das@example.com', '9735379907', N'Kolkata', N'West Bengal', '2024-04-30'),
    (28, N'Gokul', N'Prakash', N'gokul.prakash@example.com', '9116372651', N'Coimbatore', N'Tamil Nadu', '2025-12-02'),
    (29, N'Ishita', N'Mehta', N'ishita.mehta@example.com', '9761222029', N'Delhi', N'Delhi', '2025-12-05'),
    (30, N'Varun', N'Iyer', N'varun.iyer@example.com', '9299752882', N'Hyderabad', N'Telangana', '2025-12-09');
GO

/* ---------------- Products (24) ----------------
   IsActive = 0 means the product is discontinued (Winter Jacket). */
INSERT INTO dbo.Products (ProductID, ProductName, Category, UnitPrice, StockQuantity, IsActive)
VALUES
    (1, N'Wireless Earbuds', N'Electronics', 2499.00, 45, 1),
    (2, N'Bluetooth Speaker', N'Electronics', 1999.00, 30, 1),
    (3, N'Smartwatch', N'Electronics', 4999.00, 20, 1),
    (4, N'Power Bank 20000mAh', N'Electronics', 1499.00, 60, 1),
    (5, N'USB-C Charger 65W', N'Electronics', 1299.00, 18, 1),
    (6, N'Mechanical Keyboard', N'Electronics', 3499.00, 15, 1),
    (7, N'Non-Stick Frying Pan', N'Home & Kitchen', 899.00, 40, 1),
    (8, N'Electric Kettle', N'Home & Kitchen', 1199.00, 35, 1),
    (9, N'Steel Water Bottle', N'Home & Kitchen', 599.00, 80, 1),
    (10, N'Mixer Grinder', N'Home & Kitchen', 3299.00, 12, 1),
    (11, N'Dinner Set 18 Pieces', N'Home & Kitchen', 2199.00, 10, 1),
    (12, N'Cotton T-Shirt', N'Clothing', 499.00, 120, 1),
    (13, N'Denim Jeans', N'Clothing', 1499.00, 70, 1),
    (14, N'Running Shoes', N'Clothing', 2999.00, 25, 1),
    (15, N'Winter Jacket', N'Clothing', 2799.00, 8, 0),
    (16, N'Python Programming Guide', N'Books', 649.00, 50, 1),
    (17, N'Data Engineering Handbook', N'Books', 899.00, 40, 1),
    (18, N'SQL Interview Prep', N'Books', 449.00, 55, 1),
    (19, N'Yoga Mat', N'Sports & Fitness', 799.00, 65, 1),
    (20, N'Dumbbell Set 5kg', N'Sports & Fitness', 1599.00, 22, 1),
    (21, N'Cricket Bat', N'Sports & Fitness', 2299.00, 14, 1),
    (22, N'Face Wash', N'Beauty & Personal Care', 299.00, 150, 1),
    (23, N'Sunscreen SPF 50', N'Beauty & Personal Care', 449.00, 90, 1),
    (24, N'Hair Dryer', N'Beauty & Personal Care', 1399.00, 16, 1);
GO

/* ---------------- Orders (50) ---------------- */
INSERT INTO dbo.Orders (OrderID, CustomerID, OrderDate, OrderStatus, PaymentMethod)
VALUES
    (1001, 26, '2025-01-07', 'Cancelled', 'UPI'),
    (1002, 9, '2025-01-08', 'Delivered', 'Cash on Delivery'),
    (1003, 13, '2025-01-22', 'Delivered', 'UPI'),
    (1004, 4, '2025-01-25', 'Delivered', 'Credit Card'),
    (1005, 7, '2025-01-26', 'Cancelled', 'UPI'),
    (1006, 22, '2025-01-27', 'Delivered', 'Net Banking'),
    (1007, 26, '2025-02-02', 'Delivered', 'Cash on Delivery'),
    (1008, 22, '2025-02-08', 'Delivered', 'Credit Card'),
    (1009, 18, '2025-02-19', 'Delivered', 'UPI'),
    (1010, 14, '2025-02-23', 'Delivered', 'Net Banking'),
    (1011, 25, '2025-02-25', 'Delivered', 'UPI'),
    (1012, 13, '2025-03-02', 'Delivered', 'UPI'),
    (1013, 2, '2025-03-03', 'Delivered', 'UPI'),
    (1014, 13, '2025-03-06', 'Delivered', 'UPI'),
    (1015, 4, '2025-03-19', 'Delivered', 'UPI'),
    (1016, 18, '2025-03-22', 'Delivered', 'Credit Card'),
    (1017, 1, '2025-04-04', 'Delivered', 'Credit Card'),
    (1018, 21, '2025-04-29', 'Delivered', 'Credit Card'),
    (1019, 22, '2025-05-05', 'Cancelled', 'Debit Card'),
    (1020, 18, '2025-05-07', 'Delivered', 'Debit Card'),
    (1021, 12, '2025-05-08', 'Delivered', 'Credit Card'),
    (1022, 21, '2025-05-13', 'Delivered', 'Debit Card'),
    (1023, 1, '2025-05-16', 'Cancelled', 'UPI'),
    (1024, 25, '2025-05-20', 'Delivered', 'Debit Card'),
    (1025, 13, '2025-06-15', 'Delivered', 'UPI'),
    (1026, 11, '2025-07-20', 'Delivered', 'Credit Card'),
    (1027, 9, '2025-07-23', 'Delivered', 'Debit Card'),
    (1028, 10, '2025-07-26', 'Delivered', 'UPI'),
    (1029, 5, '2025-07-29', 'Delivered', 'UPI'),
    (1030, 16, '2025-07-30', 'Delivered', 'UPI'),
    (1031, 8, '2025-08-26', 'Delivered', 'UPI'),
    (1032, 19, '2025-08-28', 'Delivered', 'Debit Card'),
    (1033, 1, '2025-08-29', 'Delivered', 'Credit Card'),
    (1034, 7, '2025-09-04', 'Delivered', 'Cash on Delivery'),
    (1035, 10, '2025-09-21', 'Delivered', 'Debit Card'),
    (1036, 3, '2025-09-29', 'Delivered', 'Cash on Delivery'),
    (1037, 17, '2025-10-06', 'Delivered', 'Debit Card'),
    (1038, 9, '2025-10-07', 'Delivered', 'Credit Card'),
    (1039, 12, '2025-10-28', 'Delivered', 'Credit Card'),
    (1040, 7, '2025-11-08', 'Delivered', 'Debit Card'),
    (1041, 10, '2025-11-19', 'Delivered', 'Cash on Delivery'),
    (1042, 12, '2025-11-25', 'Cancelled', 'UPI'),
    (1043, 23, '2025-11-27', 'Delivered', 'Debit Card'),
    (1044, 6, '2025-12-01', 'Delivered', 'Net Banking'),
    (1045, 27, '2025-12-04', 'Delivered', 'UPI'),
    (1046, 17, '2025-12-06', 'Delivered', 'Debit Card'),
    (1047, 24, '2025-12-11', 'Delivered', 'UPI'),
    (1048, 20, '2025-12-17', 'Shipped', 'Cash on Delivery'),
    (1049, 15, '2025-12-20', 'Shipped', 'UPI'),
    (1050, 19, '2025-12-24', 'Shipped', 'UPI');
GO

/* ---------------- OrderDetails (110) ----------------
   UnitPrice = catalogue price at time of sale. LineTotal is computed automatically. */
INSERT INTO dbo.OrderDetails (OrderDetailID, OrderID, ProductID, Quantity, UnitPrice, Discount)
VALUES
    (1, 1001, 6, 2, 3499.00, 0.00),
    (2, 1001, 3, 1, 4999.00, 0.10),
    (3, 1002, 24, 2, 1399.00, 0.00),
    (4, 1003, 12, 4, 499.00, 0.05),
    (5, 1003, 4, 2, 1499.00, 0.00),
    (6, 1004, 22, 4, 299.00, 0.00),
    (7, 1004, 7, 2, 899.00, 0.00),
    (8, 1004, 12, 3, 499.00, 0.00),
    (9, 1005, 7, 1, 899.00, 0.10),
    (10, 1005, 13, 2, 1499.00, 0.05),
    (11, 1005, 14, 3, 2999.00, 0.00),
    (12, 1006, 13, 1, 1499.00, 0.15),
    (13, 1006, 12, 2, 499.00, 0.05),
    (14, 1007, 11, 1, 2199.00, 0.05),
    (15, 1008, 2, 2, 1999.00, 0.15),
    (16, 1009, 16, 2, 649.00, 0.00),
    (17, 1009, 23, 2, 449.00, 0.15),
    (18, 1009, 2, 1, 1999.00, 0.15),
    (19, 1010, 22, 4, 299.00, 0.00),
    (20, 1010, 24, 1, 1399.00, 0.00),
    (21, 1011, 18, 3, 449.00, 0.10),
    (22, 1011, 19, 1, 799.00, 0.10),
    (23, 1011, 1, 2, 2499.00, 0.05),
    (24, 1011, 5, 1, 1299.00, 0.10),
    (25, 1012, 10, 2, 3299.00, 0.10),
    (26, 1012, 20, 1, 1599.00, 0.15),
    (27, 1013, 5, 2, 1299.00, 0.00),
    (28, 1013, 22, 3, 299.00, 0.15),
    (29, 1013, 2, 2, 1999.00, 0.15),
    (30, 1014, 23, 4, 449.00, 0.00),
    (31, 1014, 9, 2, 599.00, 0.00),
    (32, 1015, 11, 2, 2199.00, 0.00),
    (33, 1016, 16, 1, 649.00, 0.05),
    (34, 1016, 10, 1, 3299.00, 0.15),
    (35, 1016, 7, 1, 899.00, 0.00),
    (36, 1016, 9, 2, 599.00, 0.00),
    (37, 1017, 8, 1, 1199.00, 0.15),
    (38, 1017, 11, 2, 2199.00, 0.00),
    (39, 1017, 14, 3, 2999.00, 0.00),
    (40, 1017, 20, 2, 1599.00, 0.05),
    (41, 1018, 12, 2, 499.00, 0.15),
    (42, 1018, 7, 1, 899.00, 0.15),
    (43, 1019, 19, 2, 799.00, 0.00),
    (44, 1019, 3, 1, 4999.00, 0.10),
    (45, 1020, 9, 1, 599.00, 0.00),
    (46, 1021, 17, 3, 899.00, 0.00),
    (47, 1022, 3, 2, 4999.00, 0.15),
    (48, 1023, 4, 2, 1499.00, 0.10),
    (49, 1023, 11, 2, 2199.00, 0.05),
    (50, 1024, 22, 2, 299.00, 0.15),
    (51, 1024, 7, 1, 899.00, 0.00),
    (52, 1024, 10, 2, 3299.00, 0.15),
    (53, 1024, 6, 2, 3499.00, 0.00),
    (54, 1025, 23, 2, 449.00, 0.00),
    (55, 1026, 23, 3, 449.00, 0.05),
    (56, 1026, 14, 3, 2999.00, 0.15),
    (57, 1026, 3, 2, 4999.00, 0.05),
    (58, 1026, 9, 1, 599.00, 0.00),
    (59, 1027, 1, 1, 2499.00, 0.00),
    (60, 1028, 19, 2, 799.00, 0.10),
    (61, 1029, 20, 1, 1599.00, 0.15),
    (62, 1029, 3, 1, 4999.00, 0.10),
    (63, 1030, 6, 1, 3499.00, 0.00),
    (64, 1031, 12, 1, 499.00, 0.05),
    (65, 1031, 17, 2, 899.00, 0.00),
    (66, 1032, 14, 3, 2999.00, 0.15),
    (67, 1032, 23, 3, 449.00, 0.00),
    (68, 1033, 23, 4, 449.00, 0.00),
    (69, 1033, 1, 1, 2499.00, 0.15),
    (70, 1034, 23, 2, 449.00, 0.10),
    (71, 1034, 5, 1, 1299.00, 0.00),
    (72, 1034, 1, 1, 2499.00, 0.10),
    (73, 1035, 8, 2, 1199.00, 0.00),
    (74, 1036, 2, 2, 1999.00, 0.15),
    (75, 1037, 11, 1, 2199.00, 0.00),
    (76, 1037, 8, 2, 1199.00, 0.00),
    (77, 1038, 11, 1, 2199.00, 0.00),
    (78, 1038, 12, 4, 499.00, 0.00),
    (79, 1038, 4, 2, 1499.00, 0.15),
    (80, 1039, 9, 2, 599.00, 0.10),
    (81, 1039, 13, 1, 1499.00, 0.00),
    (82, 1039, 18, 4, 449.00, 0.00),
    (83, 1039, 5, 1, 1299.00, 0.00),
    (84, 1040, 11, 2, 2199.00, 0.00),
    (85, 1041, 10, 1, 3299.00, 0.00),
    (86, 1041, 8, 1, 1199.00, 0.10),
    (87, 1042, 14, 2, 2999.00, 0.15),
    (88, 1043, 22, 2, 299.00, 0.15),
    (89, 1043, 5, 2, 1299.00, 0.10),
    (90, 1043, 7, 1, 899.00, 0.00),
    (91, 1043, 6, 1, 3499.00, 0.05),
    (92, 1044, 2, 2, 1999.00, 0.10),
    (93, 1044, 4, 2, 1499.00, 0.00),
    (94, 1044, 8, 1, 1199.00, 0.10),
    (95, 1045, 3, 1, 4999.00, 0.00),
    (96, 1046, 2, 2, 1999.00, 0.00),
    (97, 1046, 13, 2, 1499.00, 0.00),
    (98, 1046, 14, 3, 2999.00, 0.15),
    (99, 1046, 12, 3, 499.00, 0.15),
    (100, 1047, 20, 1, 1599.00, 0.10),
    (101, 1047, 14, 3, 2999.00, 0.05),
    (102, 1047, 19, 1, 799.00, 0.00),
    (103, 1048, 14, 3, 2999.00, 0.00),
    (104, 1048, 13, 4, 1499.00, 0.00),
    (105, 1048, 17, 4, 899.00, 0.10),
    (106, 1049, 14, 2, 2999.00, 0.00),
    (107, 1049, 20, 2, 1599.00, 0.10),
    (108, 1049, 23, 1, 449.00, 0.10),
    (109, 1050, 14, 1, 2999.00, 0.10),
    (110, 1050, 4, 1, 1499.00, 0.05);
GO

SET NOCOUNT OFF;
GO

/* Quick verification - expected: Customers 30, Products 24, Orders 50, OrderDetails 110 */
SELECT 'Customers' AS TableName, COUNT(*) AS RowCnt FROM dbo.Customers
UNION ALL SELECT 'Products', COUNT(*) FROM dbo.Products
UNION ALL SELECT 'Orders', COUNT(*) FROM dbo.Orders
UNION ALL SELECT 'OrderDetails', COUNT(*) FROM dbo.OrderDetails;
GO


/* =========================  BEGIN queries/04_basic_queries.sql  ========================= */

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


/* =========================  BEGIN queries/05_aggregate_queries.sql  ========================= */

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


/* =========================  BEGIN queries/06_joins.sql  ========================= */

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


/* =========================  BEGIN queries/07_subqueries.sql  ========================= */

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


/* =========================  BEGIN queries/08_ctes_and_case.sql  ========================= */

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


/* =========================  BEGIN queries/09_window_functions.sql  ========================= */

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


/* =========================  BEGIN queries/10_business_analysis.sql  ========================= */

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


/* =========================  BEGIN views/11_views.sql  ========================= */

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


/* =========================  BEGIN indexes/12_indexes.sql  ========================= */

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

PRINT 'RetailSalesAnalytics: all scripts completed.';
GO
