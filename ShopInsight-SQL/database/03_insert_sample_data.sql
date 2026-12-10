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
