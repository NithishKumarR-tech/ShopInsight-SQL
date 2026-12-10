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
