/* =================================================================
   CONTOSO JOINS — WORKED EXAMPLES (SQL Server / T-SQL)
   -----------------------------------------------------------------
   A 7-table slice of the Contoso retail schema, sized to be small
   enough to reason about by eye but realistic enough to demonstrate
   every JOIN type meaningfully. Companion to the interactive
   "Join Atlas" HTML lesson and the course lecture plan.

   Run this whole script once to build the schema and load data,
   then run each numbered example independently.
   ================================================================= */

-- -----------------------------------------------------------------
-- 0. CLEAN SLATE (safe to re-run)
-- -----------------------------------------------------------------
DROP TABLE IF EXISTS FactSales;
DROP TABLE IF EXISTS DimProduct;
DROP TABLE IF EXISTS DimProductCategory;
DROP TABLE IF EXISTS DimEmployee;
DROP TABLE IF EXISTS DimStore;
DROP TABLE IF EXISTS DimCustomer;
DROP TABLE IF EXISTS DimPromotion;
GO

-- -----------------------------------------------------------------
-- 1. SCHEMA
-- -----------------------------------------------------------------
CREATE TABLE DimStore (
    StoreKey     INT PRIMARY KEY,
    StoreName    NVARCHAR(100) NOT NULL,
    City         NVARCHAR(100) NOT NULL,
    Country      NVARCHAR(100) NOT NULL,
    OpenDate     DATE NOT NULL
);

CREATE TABLE DimEmployee (
    EmployeeKey   INT PRIMARY KEY,
    EmployeeName  NVARCHAR(100) NOT NULL,
    Title         NVARCHAR(100) NOT NULL,
    ManagerKey    INT NULL REFERENCES DimEmployee(EmployeeKey)   -- self-referencing FK, NULL = no manager (the CEO)
);

CREATE TABLE DimProductCategory (
    ProductCategoryKey INT PRIMARY KEY,
    CategoryName        NVARCHAR(100) NOT NULL
);

CREATE TABLE DimProduct (
    ProductKey          INT PRIMARY KEY,
    ProductName         NVARCHAR(100) NOT NULL,
    ProductCategoryKey  INT NOT NULL REFERENCES DimProductCategory(ProductCategoryKey),
    UnitPrice           DECIMAL(10,2) NOT NULL
);

CREATE TABLE DimCustomer (
    CustomerKey   INT PRIMARY KEY,
    CustomerName  NVARCHAR(100) NOT NULL,
    City          NVARCHAR(100) NOT NULL,
    Country       NVARCHAR(100) NOT NULL
);

CREATE TABLE DimPromotion (
    PromotionKey     INT PRIMARY KEY,
    PromotionName    NVARCHAR(100) NOT NULL,
    DiscountPercent  DECIMAL(5,2) NOT NULL
);

-- NOTE: FactSales.ProductKey is INTENTIONALLY left without a foreign key
-- constraint. In a real warehouse fed by ETL from multiple source systems,
-- it's common for a fact row to reference a dimension key that has since
-- been deleted or was never loaded correctly. We deliberately allow one
-- such row here (SalesKey 10) so RIGHT JOIN and FULL OUTER JOIN have a
-- real data-quality problem to demonstrate, not just an abstract example.
CREATE TABLE FactSales (
    SalesKey       INT PRIMARY KEY,
    StoreKey       INT NOT NULL REFERENCES DimStore(StoreKey),
    ProductKey     INT NOT NULL,                                   -- no FK, see note above
    CustomerKey    INT NOT NULL REFERENCES DimCustomer(CustomerKey),
    EmployeeKey    INT NOT NULL REFERENCES DimEmployee(EmployeeKey),
    PromotionKey   INT NULL REFERENCES DimPromotion(PromotionKey), -- NULL = no promotion applied
    SalesDate      DATE NOT NULL,
    Quantity       INT NOT NULL,
    SalesAmount    DECIMAL(10,2) NOT NULL
);
GO

-- -----------------------------------------------------------------
-- 2. SEED DATA
-- -----------------------------------------------------------------
INSERT INTO DimStore (StoreKey, StoreName, City, Country, OpenDate) VALUES
(1, N'Contoso Downtown', N'Seattle',  N'USA', '2015-03-01'),
(2, N'Contoso Riverside', N'Portland', N'USA', '2016-07-15'),
(3, N'Contoso Lakeside',  N'Chicago',  N'USA', '2014-11-20'),
(4, N'Contoso Harbor',    N'Boston',   N'USA', '2018-01-10'),
(5, N'Contoso Plaza',     N'Miami',    N'USA', '2019-05-05'),
(6, N'Contoso Summit',    N'Denver',   N'USA', '2021-09-01');  -- newly opened, no sales yet

INSERT INTO DimEmployee (EmployeeKey, EmployeeName, Title, ManagerKey) VALUES
(1, N'Alice Chen',     N'VP Sales',         NULL),
(2, N'Brian Osei',     N'Regional Manager', 1),
(3, N'Carla Nunez',    N'Regional Manager', 1),
(4, N'David Kim',      N'Sales Associate',  2),
(5, N'Elena Petrova',  N'Sales Associate',  2),
(6, N'Farid Haddad',   N'Sales Associate',  3),
(7, N'Grace Liu',      N'Sales Associate',  3);

INSERT INTO DimProductCategory (ProductCategoryKey, CategoryName) VALUES
(1, N'Computers'),
(2, N'Audio'),
(3, N'Accessories');

INSERT INTO DimProduct (ProductKey, ProductName, ProductCategoryKey, UnitPrice) VALUES
(1, N'Contoso Laptop 15',           1, 950.00),
(2, N'Contoso Laptop 13',           1, 820.00),
(3, N'Contoso Desktop Tower',       1, 1100.00),
(4, N'Contoso Wireless Headphones', 2, 120.00),
(5, N'Contoso Bluetooth Speaker',   2, 75.00),
(6, N'Contoso Earbuds Pro',         2, 95.00),   -- never sold
(7, N'Contoso USB-C Hub',           3, 40.00),
(8, N'Contoso Laptop Sleeve',       3, 25.00),   -- never sold
(9, N'Contoso Wireless Mouse',      3, 30.00);

INSERT INTO DimCustomer (CustomerKey, CustomerName, City, Country) VALUES
(1, N'Amara Osei',     N'Accra',     N'Ghana'),
(2, N'Liu Wei',        N'Shanghai',  N'China'),
(3, N'Priya Nair',     N'Mumbai',    N'India'),
(4, N'Carlos Mendes',  N'Lisbon',    N'Portugal'),
(5, N'Sofia Rossi',    N'Milan',     N'Italy'),
(6, N'Noah Bennett',   N'Toronto',   N'Canada'),   -- never purchased
(7, N'Mia Johansson',  N'Stockholm', N'Sweden'),   -- never purchased
(8, N'Omar Farouk',    N'Cairo',     N'Egypt');

INSERT INTO DimPromotion (PromotionKey, PromotionName, DiscountPercent) VALUES
(1, N'Spring Sale',        10.00),
(2, N'Clearance',          25.00),
(3, N'Loyalty Discount',    5.00);

INSERT INTO FactSales (SalesKey, StoreKey, ProductKey, CustomerKey, EmployeeKey, PromotionKey, SalesDate, Quantity, SalesAmount) VALUES
(1,  1, 1,  1, 4, 1,    '2024-01-05', 1, 950.00),
(2,  1, 4,  2, 4, NULL, '2024-01-06', 2, 240.00),
(3,  2, 2,  3, 5, NULL, '2024-01-10', 1, 820.00),
(4,  2, 7,  1, 5, 2,    '2024-01-12', 3, 120.00),
(5,  3, 5,  4, 6, NULL, '2024-01-15', 1, 75.00),
(6,  3, 9,  5, 6, 1,    '2024-01-16', 2, 60.00),
(7,  4, 1,  8, 7, NULL, '2024-01-20', 1, 950.00),
(8,  4, 3,  1, 7, 3,    '2024-01-22', 1, 1100.00),
(9,  1, 4,  2, 4, NULL, '2024-02-01', 1, 120.00),
(10, 2, 99, 3, 5, NULL, '2024-02-03', 1, 60.00),   -- ProductKey 99 does not exist: simulated data-quality issue
(11, 5, 2,  4, 6, NULL, '2024-02-05', 1, 820.00),
(12, 5, 7,  5, 6, NULL, '2024-02-06', 2, 80.00),
(13, 3, 1,  8, 7, 2,    '2024-02-10', 1, 950.00),
(14, 4, 9,  1, 7, NULL, '2024-02-12', 1, 30.00),
(15, 1, 5,  2, 4, 1,    '2024-02-14', 2, 150.00);
GO


/* =================================================================
   3. WORKED EXAMPLES — ONE PER JOIN TYPE
   ================================================================= */

-- -----------------------------------------------------------------
-- 3.1  INNER JOIN
-- Concept: keep only rows that match on both sides.
-- Business question: "Show every sale together with its product name,
-- but only for products that still exist in the catalog."
-- Expected: 14 rows (SalesKey 10 is dropped — it references
-- ProductKey 99, which does not exist in DimProduct).
-- -----------------------------------------------------------------
SELECT
    f.SalesKey,
    p.ProductName,
    f.Quantity,
    f.SalesAmount
FROM FactSales f
INNER JOIN DimProduct p
    ON f.ProductKey = p.ProductKey
ORDER BY f.SalesKey;
GO

-- -----------------------------------------------------------------
-- 3.2  LEFT JOIN
-- Concept: keep every row from the left table, matched where possible.
-- Business question: "List every store together with how many sales
-- it has recorded, including brand-new stores with zero sales."
-- Expected: 6 rows — one per store. Contoso Summit shows 0.
-- -----------------------------------------------------------------
SELECT
    s.StoreKey,
    s.StoreName,
    COUNT(f.SalesKey) AS NumberOfSales
FROM DimStore s
LEFT JOIN FactSales f
    ON s.StoreKey = f.StoreKey
GROUP BY s.StoreKey, s.StoreName
ORDER BY s.StoreKey;
GO

-- -----------------------------------------------------------------
-- 3.3  RIGHT JOIN
-- Concept: mirror of LEFT JOIN — keep every row from the right table.
-- Business question: "A data engineer is auditing FactSales — show
-- every sale together with its product name where available, even
-- if the product reference turns out to be broken."
-- Expected: 15 rows. SalesKey 10 shows a NULL ProductName.
-- -----------------------------------------------------------------
SELECT
    p.ProductName,
    f.SalesKey,
    f.ProductKey,
    f.SalesAmount
FROM DimProduct p
RIGHT JOIN FactSales f
    ON p.ProductKey = f.ProductKey
ORDER BY f.SalesKey;
GO

-- -----------------------------------------------------------------
-- 3.4  FULL OUTER JOIN
-- Concept: everything from both sides — the union of LEFT and RIGHT.
-- Business question: "Reconcile the product catalog against the
-- sales log: show every product (even ones never sold) and every
-- sale (even ones referencing a missing product), in one pass."
-- Expected: 17 rows = 14 matched + 2 products never sold
-- (Earbuds Pro, Laptop Sleeve) + 1 sale with a broken product key.
-- -----------------------------------------------------------------
SELECT
    p.ProductKey,
    p.ProductName,
    f.SalesKey,
    f.SalesAmount
FROM DimProduct p
FULL OUTER JOIN FactSales f
    ON p.ProductKey = f.ProductKey
ORDER BY p.ProductKey, f.SalesKey;
GO

-- -----------------------------------------------------------------
-- 3.5  LEFT ANTI JOIN  (pattern: LEFT JOIN + WHERE ... IS NULL)
-- Concept: only left rows with NO match at all. Not a keyword —
-- a LEFT JOIN filtered down to just the unmatched rows.
-- Business question: "Customer success wants a win-back list:
-- every customer who has never made a purchase."
-- Expected: 2 rows (Noah Bennett, Mia Johansson).
-- -----------------------------------------------------------------
SELECT
    c.CustomerKey,
    c.CustomerName,
    c.City
FROM DimCustomer c
LEFT JOIN FactSales f
    ON c.CustomerKey = f.CustomerKey
WHERE f.SalesKey IS NULL;
GO

-- -----------------------------------------------------------------
-- 3.6  SELF JOIN
-- Concept: a table joined to a copy of itself, for rows that relate
-- to other rows in the same table.
-- Business question: "HR wants a simple org chart: every employee's
-- name next to their direct manager's name."
-- Expected: 7 rows. Alice Chen (the VP) shows a NULL manager.
-- -----------------------------------------------------------------
SELECT
    e.EmployeeName AS Employee,
    e.Title        AS EmployeeTitle,
    m.EmployeeName AS Manager
FROM DimEmployee e
LEFT JOIN DimEmployee m
    ON e.ManagerKey = m.EmployeeKey
ORDER BY m.EmployeeName, e.EmployeeName;
GO

-- -----------------------------------------------------------------
-- 3.7  CROSS JOIN
-- Concept: no join condition — every row on the left paired with
-- every row on the right. Row count = left rows x right rows.
-- Business question: "Merchandising is planning a flash sale and
-- wants a starter worksheet: every product paired with every
-- active promotion, to manually mark which combos are allowed."
-- Expected: 27 rows (9 products x 3 promotions).
-- -----------------------------------------------------------------
SELECT
    p.ProductName,
    pr.PromotionName,
    pr.DiscountPercent
FROM DimProduct p
CROSS JOIN DimPromotion pr
ORDER BY p.ProductName, pr.PromotionName;
GO
