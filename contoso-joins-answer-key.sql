/* =================================================================
   CONTOSO JOINS — ANSWER KEY (INSTRUCTOR ONLY)
   -----------------------------------------------------------------
   Model solutions for contoso-joins-assignment.md.
   Run contoso-joins-examples.sql first to build the schema and data.
   Do not distribute this file to students.
   ================================================================= */

-- ===================================================================
-- INNER JOIN
-- ===================================================================

-- 1a. Clean sales log: sale + product name + category name,
--     only for products that still exist in the catalog.
-- Expected: 14 rows.
SELECT
    f.SalesKey,
    p.ProductName,
    pc.CategoryName,
    f.SalesAmount
FROM FactSales f
INNER JOIN DimProduct p
    ON f.ProductKey = p.ProductKey
INNER JOIN DimProductCategory pc
    ON p.ProductCategoryKey = pc.ProductCategoryKey
ORDER BY f.SalesKey;

-- 1b. Total revenue by category, counting only sales tied to a
--     product that actually exists in the catalog.
-- Expected: 3 rows (Computers, Audio, Accessories).
SELECT
    pc.CategoryName,
    SUM(f.SalesAmount) AS TotalRevenue
FROM FactSales f
INNER JOIN DimProduct p
    ON f.ProductKey = p.ProductKey
INNER JOIN DimProductCategory pc
    ON p.ProductCategoryKey = pc.ProductCategoryKey
GROUP BY pc.CategoryName
ORDER BY TotalRevenue DESC;


-- ===================================================================
-- LEFT JOIN
-- ===================================================================

-- 2a. Every store with its total number of sales, including stores
--     with zero sales.
-- Expected: 6 rows. Contoso Summit = 0.
SELECT
    s.StoreName,
    COUNT(f.SalesKey) AS NumberOfSales
FROM DimStore s
LEFT JOIN FactSales f
    ON s.StoreKey = f.StoreKey
GROUP BY s.StoreName
ORDER BY NumberOfSales DESC;

-- 2b. Every employee with how many sales they've closed, including
--     employees (the managers) with zero.
-- Expected: 7 rows. Alice, Brian, Carla = 0.
SELECT
    e.EmployeeName,
    e.Title,
    COUNT(f.SalesKey) AS NumberOfSales
FROM DimEmployee e
LEFT JOIN FactSales f
    ON e.EmployeeKey = f.EmployeeKey
GROUP BY e.EmployeeName, e.Title
ORDER BY NumberOfSales DESC;


-- ===================================================================
-- RIGHT JOIN
-- ===================================================================

-- 3a. Every sale with its product name where available, keeping
--     every sale even if the product reference is broken.
-- Expected: 15 rows. SalesKey 10 has a NULL ProductName.
SELECT
    p.ProductName,
    f.SalesKey,
    f.ProductKey,
    f.SalesAmount
FROM DimProduct p
RIGHT JOIN FactSales f
    ON p.ProductKey = f.ProductKey
ORDER BY f.SalesKey;

-- 3b. Same validation, flagging which sales have a broken product
--     reference.
-- Expected: 15 rows. SalesKey 10 flagged 'MISSING'.
SELECT
    f.SalesKey,
    f.ProductKey,
    CASE WHEN p.ProductKey IS NULL THEN 'MISSING' ELSE 'OK' END AS ProductStatus
FROM DimProduct p
RIGHT JOIN FactSales f
    ON p.ProductKey = f.ProductKey
ORDER BY f.SalesKey;


-- ===================================================================
-- FULL OUTER JOIN
-- ===================================================================

-- 4a. Full reconciliation: every product (even never sold) and every
--     sale (even with a missing product), in one result.
-- Expected: 17 rows.
SELECT
    p.ProductKey,
    p.ProductName,
    f.SalesKey,
    f.SalesAmount
FROM DimProduct p
FULL OUTER JOIN FactSales f
    ON p.ProductKey = f.ProductKey
ORDER BY p.ProductKey, f.SalesKey;

-- 4b. Just the mismatches from that reconciliation: products never
--     sold, and sales referencing a missing product.
-- Expected: 3 rows (2 never-sold products + 1 orphan sale).
SELECT
    p.ProductKey,
    p.ProductName,
    f.SalesKey,
    f.SalesAmount
FROM DimProduct p
FULL OUTER JOIN FactSales f
    ON p.ProductKey = f.ProductKey
WHERE p.ProductKey IS NULL OR f.SalesKey IS NULL;


-- ===================================================================
-- LEFT ANTI JOIN  (LEFT JOIN + WHERE ... IS NULL)
-- ===================================================================

-- 5a. Win-back list: customers who have never purchased.
-- Expected: 2 rows (Noah Bennett, Mia Johansson).
SELECT
    c.CustomerName,
    c.City
FROM DimCustomer c
LEFT JOIN FactSales f
    ON c.CustomerKey = f.CustomerKey
WHERE f.SalesKey IS NULL;

-- 5b. Products that have never been sold at all.
-- Expected: 2 rows (Contoso Earbuds Pro, Contoso Laptop Sleeve).
SELECT
    p.ProductName
FROM DimProduct p
LEFT JOIN FactSales f
    ON p.ProductKey = f.ProductKey
WHERE f.SalesKey IS NULL;


-- ===================================================================
-- SELF JOIN
-- ===================================================================

-- 6a. Org chart export: employee name next to manager name.
-- Expected: 7 rows. Alice Chen shows a NULL manager.
SELECT
    e.EmployeeName AS Employee,
    m.EmployeeName AS Manager
FROM DimEmployee e
LEFT JOIN DimEmployee m
    ON e.ManagerKey = m.EmployeeKey
ORDER BY m.EmployeeName, e.EmployeeName;

-- 6b. Peer pairs: employees who share the same direct manager,
--     each pair listed once, nobody paired with themselves.
-- Expected: 3 rows -> (Brian,Carla), (David,Elena), (Farid,Grace).
SELECT
    e1.EmployeeName AS Employee1,
    e2.EmployeeName AS Employee2
FROM DimEmployee e1
INNER JOIN DimEmployee e2
    ON e1.ManagerKey = e2.ManagerKey
    AND e1.EmployeeKey < e2.EmployeeKey   -- avoids self-pairing and duplicate mirrored pairs
WHERE e1.ManagerKey IS NOT NULL
ORDER BY Employee1;


-- ===================================================================
-- CROSS JOIN
-- ===================================================================

-- 7a. Flash-sale worksheet: every product paired with every
--     promotion.
-- Expected: 27 rows (9 products x 3 promotions).
SELECT
    p.ProductName,
    pr.PromotionName
FROM DimProduct p
CROSS JOIN DimPromotion pr
ORDER BY p.ProductName, pr.PromotionName;

-- 7b. Same worksheet, trimmed to just the Accessories category.
-- Expected: 9 rows (3 accessory products x 3 promotions).
SELECT
    p.ProductName,
    pr.PromotionName
FROM DimProduct p
INNER JOIN DimProductCategory pc
    ON p.ProductCategoryKey = pc.ProductCategoryKey
CROSS JOIN DimPromotion pr
WHERE pc.CategoryName = 'Accessories'
ORDER BY p.ProductName, pr.PromotionName;
