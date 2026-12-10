# Validation Notes

## Honest status

These scripts have **not been executed on Microsoft SQL Server**. They were prepared without access to a SQL Server instance. The checks below were performed instead, and you should run the SSMS checklist before relying on the project or presenting results as tested.

## Checks already performed (outside SQL Server)

| Check | Result |
|---|---|
| Every batch in all 12 script files parsed with the `sqlglot` T-SQL parser | 0 parse errors |
| Sample data loaded into a SQLite copy by automatically translating `03_insert_sample_data.sql` | 30 / 24 / 50 / 110 rows loaded |
| All SELECT queries and the 4 views auto-translated to SQLite and run against that copy | 73 of 75 SELECTs ran; the 2 that could not run use SQL Server-only features (`DATEPART(QUARTER…)` label in BQ3 and `sys.indexes` in file 12) |
| BQ1, BQ4, BQ11 and BQ13 results from SQLite compared with an independent Python calculation | Numbers matched |

What these checks do **not** prove: SQL Server-specific behaviour such as `CREATE DATABASE`, constraints, the persisted computed column, `CREATE OR ALTER VIEW`, index creation, `CONVERT(CHAR(7), date, 120)`, `DATENAME`, and exact decimal formatting.

## SSMS validation checklist

Run `RetailSalesAnalytics_Complete.sql` (or files 01–12 in order) and tick each item:

- [ ] Script completes with no red error messages in the **Messages** tab.
- [ ] Row counts: Customers 30, Products 24, Orders 50, OrderDetails 110.
- [ ] `SELECT TOP 5 * FROM dbo.OrderDetails;` shows a populated `LineTotal` column.
- [ ] BQ1 TotalRevenue = **268357.60**, CompletedOrders = **45**, AvgOrderValue = **5963.50**.
- [ ] View query V4 (`SUM(LineTotal) FROM vw_SalesLineItems`) also returns **268357.60**.
- [ ] BQ2 has 12 rows (2025-01 to 2025-12) and its Revenue column adds up to 268357.60.
- [ ] BQ9 returns customers 28, 29, 30. BQ10 returns products 15 and 21.
- [ ] BQ11 returns 20 rows (3 per city; Pune has 2 buyers).
- [ ] File 12 index listing shows the 5 `IX_` indexes.
- [ ] Compare remaining results with `expected_outputs.md`.

## Constraint tests (each should FAIL with an error, proving the constraint works)

```sql
USE RetailSalesAnalytics;
-- Duplicate e-mail -> UNIQUE violation
INSERT INTO dbo.Customers VALUES (99, N'Test', N'User', N'arjun.ramesh@example.com', NULL, N'Chennai', N'Tamil Nadu', '2025-01-01');
-- Negative price -> CHECK violation
INSERT INTO dbo.Products VALUES (99, N'Test Product', N'Books', -10, 5, 1);
-- Unknown customer -> FOREIGN KEY violation
INSERT INTO dbo.Orders VALUES (9999, 999, '2025-06-01', 'Delivered', 'UPI');
-- Invalid status -> CHECK violation
INSERT INTO dbo.Orders VALUES (9998, 1, '2025-06-01', 'Returned', 'UPI');
```

## If something fails

| Symptom | Likely cause / fix |
|---|---|
| `Incorrect syntax near 'OR'` on CREATE OR ALTER VIEW | SQL Server older than 2016 SP1 → use `DROP VIEW IF EXISTS` then `CREATE VIEW` |
| `Incorrect syntax near 'IF'` on DROP ... IF EXISTS | SQL Server older than 2016 → upgrade, or use `IF OBJECT_ID(...) IS NOT NULL DROP ...` |
| Cannot drop database because it is in use | Close other query windows connected to it, then re-run file 01 |
| Day names not in English (BQ18) | Session language differs; run `SET LANGUAGE us_english;` first |

After your own run succeeds, you can change the README "Validation Status" section to say the scripts were tested on your SQL Server version.
