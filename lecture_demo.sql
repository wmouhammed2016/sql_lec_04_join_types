-- =====================================================================
-- PRIMER: COALESCE() and CASE WHEN ... THEN ... END
-- =====================================================================
-- These aren't join types — they're two small tools you'll lean on
-- constantly ONCE you start joining, because joins are exactly what
-- introduces NULLs into a result set (a LEFT JOIN row with no match,
-- a FULL OUTER JOIN row that only exists on one side). Both show up
-- again inside the JOIN case studies below, so let's get comfortable
-- with them here first, against plain DimCustomer, before that.

-- ---------------------------------------------------------------------
-- COALESCE(expr1, expr2, ...) returns the first NON-NULL value in the
-- list, left to right, and stops there. Think of it as "use this
-- value, but if it's NULL, fall back to that one instead — and if
-- that's ALSO NULL, fall back again. And if both are NULL then you can
-- go with the last value that should fill the two blanks now."
-- ---------------------------------------------------------------------
-- Real case: customer support is building an outreach list and needs
-- ONE "BestContact" column per customer. Not every row has a phone
-- number on file — some are NULL. Support wants to try the phone
-- first, fall back to email if there's no phone, and show a plain
-- placeholder if a customer somehow has neither.
SELECT
    CustomerKey,
    CONCAT(FirstName, ' ', LastName) AS CustomerName,
    COALESCE(Phone, EmailAddress, 'No contact on file') AS BestContact
FROM DimCustomer;

-- Without COALESCE, a query that only reads Phone would just show NULL
-- for every customer without one — exactly the kind of silent gap
-- you'll see again once NULLs start showing up from LEFT JOIN and
-- FULL OUTER JOIN. (That's the same pattern behind COALESCE(SUM(...), 0)
-- in the LEFT JOIN case study below.)

-- ---------------------------------------------------------------------
-- CASE WHEN ... THEN ... [ELSE ...] END is inline if/else logic that
-- evaluates row by row and returns a value you can SELECT, filter on,
-- or GROUP BY — a small decision tree built directly into the query.
-- ---------------------------------------------------------------------
-- Real case: marketing wants customers segmented into income tiers for
-- a targeted campaign, without exporting anything to Excel first.
SELECT
    CustomerKey,
    CONCAT(FirstName, ' ', LastName) AS CustomerName,
    YearlyIncome,
    CASE
        WHEN YearlyIncome < 30000 THEN 'Low Income'
        WHEN YearlyIncome < 80000 THEN 'Mid Income'
        ELSE 'High Income'
    END AS IncomeTier
FROM DimCustomer;

-- Note the ELSE: without one, any row that doesn't match a WHEN falls
-- through as NULL instead of erroring — worth knowing on purpose,
-- since it's the same "silent NULL" trap COALESCE exists to catch.
--
-- You'll see this exact pattern again in the FULL OUTER JOIN case
-- study below, labeling each row as 'Never sold' or 'Orphaned
-- ProductKey' depending on which side of the join it came from.
-- ---------------------------------------------------------------------
-- This is how to query the two tables without any JOINs
SELECT * 
FROM DimCustomer;
SELECT *
FROM DimProduct;
-- =====================================================================
-- CASE STUDY: INNER JOIN — ContosoRetailDW
-- =====================================================================
-- Business context:
-- You're the analyst supporting Contoso's online sales team. Ahead of
-- next quarter's planning meeting, the merchandising manager asks for
-- a clean order-level report: for every online sale, she wants to see
-- who bought it, what product they bought, and which product category
-- it falls under.
--
-- The catch: FactOnlineSales is fed by an automated ETL pipeline, and
-- it's a known issue that a handful of rows reference a ProductKey that
-- no longer exists in DimProduct (discontinued items purged from the
-- catalog). The manager explicitly does NOT want those broken rows in
-- this report — she only wants sales that tie back to a product that
-- can still be found in the catalog today. That's exactly the situation
-- INNER JOIN is built for: keep only the rows that match on both sides.
--
-- Your task:
-- Write ONE query that returns, for every online sale with a valid
-- product reference:
--   - Customer full name  (DimCustomer: FirstName, LastName)
--   - Product name         (DimProduct: ProductName)
--   - Product category name (DimProductCategory: ProductCategoryName)
--   - Sales amount          (FactOnlineSales: SalesAmount)
--
-- Tables you'll need (chain them together with INNER JOIN):
--   FactOnlineSales  -> DimCustomer          on CustomerKey
--   FactOnlineSales  -> DimProduct           on ProductKey
--   DimProduct       -> DimProductSubcategory on ProductSubcategoryKey
--   DimProductSubcategory -> DimProductCategory on ProductCategoryKey
--
-- Bonus (once the base query works):
-- Turn it into a summary for the sales director instead: total revenue
-- (SUM of SalesAmount) per product category, still counting only sales
-- tied to a product that actually exists in the catalog.
--
-- Write your query below this line.
-- ---------------------------------------------------------------------
SELECT
    fos.SalesOrderNumber,
    CONCAT(dc.FirstName, ' ', dc.LastName) AS CustomerName,
    dp.ProductName,
    dpc.ProductCategoryName,
    fos.SalesAmount
FROM FactOnlineSales AS fos
INNER JOIN DimCustomer AS dc
    ON fos.CustomerKey = dc.CustomerKey
INNER JOIN DimProduct AS dp
    ON fos.ProductKey = dp.ProductKey
INNER JOIN DimProductSubcategory AS dpsc
    ON dp.ProductSubcategoryKey = dpsc.ProductSubcategoryKey
INNER JOIN DimProductCategory as dpc
    ON dpsc.ProductCategoryKey = dpc.ProductCategoryKey
ORDER BY fos.SalesOrderNumber;

-- Now, we need to build the bonus revenue per category
SELECT
    dpc.ProductCategoryName AS CategoryName,
    SUM(fos.SalesAmount) AS CategoryRevenue
FROM FactOnlineSales AS fos
INNER JOIN DimCustomer AS dc
    ON fos.CustomerKey = dc.CustomerKey
INNER JOIN DimProduct AS dp
    ON fos.ProductKey = dp.ProductKey
INNER JOIN DimProductSubcategory AS dpsc
    ON dp.ProductSubcategoryKey = dpsc.ProductSubcategoryKey
INNER JOIN DimProductCategory as dpc
    ON dpsc.ProductCategoryKey = dpc.ProductCategoryKey
GROUP BY dpc.ProductCategoryName
ORDER BY CategoryRevenue DESC;

-- ---------------------------------------------------------------------

-- =====================================================================
-- CASE STUDY: LEFT JOIN — ContosoRetailDW
-- =====================================================================
-- Business context:
-- The CRM team is planning a re-engagement email campaign. Before they
-- can target anyone, they want a full customer roster showing each
-- customer's order count and total amount spent online.
--
-- The catch: last time this report was built with an INNER JOIN, it
-- silently excluded every customer who has never placed an online
-- order — which is exactly the group the campaign is trying to reach.
-- The CRM lead was annoyed to find out those customers just vanished
-- from the report instead of showing up with zero orders. This time
-- she wants EVERY customer to appear, no exceptions — customers with
-- no orders should just show 0 for order count and NULL (or 0) for
-- total spend, not disappear. That's exactly what LEFT JOIN is for:
-- keep every row on the left table, and NULL-pad the right side when
-- there's no match.
--
-- Your task:
-- Write ONE query that returns, for every customer in DimCustomer:
--   - Customer full name        (DimCustomer: FirstName, LastName)
--   - Number of online orders   (COUNT of matching FactOnlineSales rows)
--   - Total amount spent        (SUM of FactOnlineSales.SalesAmount)
--
-- Every customer must appear in the result, including ones with zero
-- orders — their order count should come back as 0, not missing.
--
-- Tables you'll need:
--   DimCustomer  LEFT JOIN  FactOnlineSales  on CustomerKey
--
-- Hint: COUNT(fos.SalesOrderNumber) (or any FactOnlineSales column)
-- correctly returns 0 for a customer with no matching rows, but
-- COUNT(*) would NOT — because a LEFT JOIN with no match still
-- produces one row per left-side customer (with NULLs on the right),
-- so COUNT(*) would count that placeholder row as 1. Think about why.
--
-- Bonus (once the base query works):
-- Marketing only wants the re-engagement candidates themselves — filter
-- the result down to customers with zero orders. (This is a preview of
-- next session's LEFT ANTI JOIN pattern: LEFT JOIN + WHERE ... IS NULL.)
--
-- Write your query below this line.

-- Base task: full customer roster, zero-order customers included.
SELECT
    dc.CustomerKey,
    CONCAT(dc.FirstName, ' ', dc.LastName) AS CustomerName,
    COUNT(DISTINCT fos.SalesOrderNumber) AS OnlineOrdersCount,
    COALESCE(SUM(fos.SalesAmount), 0) AS TotalSales
FROM DimCustomer AS dc
LEFT JOIN FactOnlineSales AS fos
    ON dc.CustomerKey = fos.CustomerKey
GROUP BY dc.CustomerKey, dc.FirstName, dc.LastName
ORDER BY OnlineOrdersCount;

-- In case we need to get ONLY the customer type individual
SELECT
    dc.CustomerKey,
    CONCAT(dc.FirstName, ' ', dc.LastName) AS CustomerName,
    COUNT(DISTINCT fos.SalesOrderNumber) AS OnlineOrdersCount,
    COALESCE(SUM(fos.SalesAmount), 0) AS TotalSales
FROM DimCustomer AS dc
LEFT JOIN FactOnlineSales AS fos
    ON dc.CustomerKey = fos.CustomerKey
WHERE dc.CustomerType != 'Company'
GROUP BY dc.CustomerKey, dc.FirstName, dc.LastName
ORDER BY OnlineOrdersCount;

-- Bonus: re-engagement candidates only (customers with zero orders).
-- Preview of the LEFT ANTI pattern: LEFT JOIN + WHERE ... IS NULL,
-- checked on the join key BEFORE any aggregation.
SELECT
    dc.CustomerKey,
    CONCAT(dc.FirstName, ' ', dc.LastName) AS CustomerName
FROM DimCustomer AS dc
LEFT JOIN FactOnlineSales AS fos
    ON dc.CustomerKey = fos.CustomerKey
WHERE fos.CustomerKey IS NULL;

-- ---------------------------------------------------------------------

-- =====================================================================
-- CASE STUDY: FULL OUTER JOIN — ContosoRetailDW
-- =====================================================================
-- Business context:
-- Data governance is auditing the product catalog ahead of a system
-- migration. They need one reconciliation report that catches problems
-- on BOTH sides at once:
--   - Products sitting in the catalog that have never actually sold
--     online (dead SKUs, maybe safe to drop from the new system).
--   - Sales rows in FactOnlineSales that reference a ProductKey no
--     longer found in DimProduct (the same orphaned-key ETL issue
--     flagged back in the INNER JOIN case — this time we want to SEE
--     those broken rows instead of quietly excluding them).
--
-- The catch: neither INNER JOIN nor LEFT JOIN can do this alone.
-- INNER JOIN would drop both problem groups. LEFT JOIN (DimProduct ->
-- FactOnlineSales) would catch the dead SKUs but still hide the
-- orphaned sales rows, because they don't exist on the left side at
-- all. Governance wants every product AND every sale in one result,
-- matched where possible and NULL-padded on whichever side is missing
-- otherwise. That's exactly what FULL OUTER JOIN is for.
--
-- Your task:
-- Write ONE query, joining DimProduct to FactOnlineSales on
-- ProductKey with a FULL OUTER JOIN, that returns:
--   - ProductKey       (from whichever side actually has it)
--   - ProductName      (DimProduct: NULL if the product was never sold)
--   - SalesOrderNumber (FactOnlineSales: NULL if the product was never sold)
--   - SalesAmount      (FactOnlineSales: NULL if the product was never sold)
--
-- Tables you'll need:
--   DimProduct  FULL OUTER JOIN  FactOnlineSales  on ProductKey
--
-- Hint: with a FULL OUTER JOIN, dp.ProductKey is NULL on rows that
-- only exist in FactOnlineSales (the orphaned-key sales), and
-- fos.ProductKey is NULL on rows that only exist in DimProduct (the
-- never-sold products) — so neither dp.ProductKey nor fos.ProductKey
-- alone is safe to report as "the" ProductKey. Use
-- COALESCE(dp.ProductKey, fos.ProductKey) to always get a value.
--
-- Bonus (once the base query works):
-- Governance doesn't want the whole reconciliation every time — narrow
-- the same query down to JUST the exceptions: never-sold products and
-- orphaned-key sales, with nothing that matched cleanly on both sides.

-- Base task: full reconciliation, matched rows plus both exception groups.
SELECT
    COALESCE(dp.ProductKey, fos.ProductKey) AS ProductKey,
    dp.ProductName,
    fos.SalesOrderNumber,
    fos.SalesAmount
FROM DimProduct AS dp
FULL OUTER JOIN FactOnlineSales AS fos
    ON dp.ProductKey = fos.ProductKey
ORDER BY ProductKey;

-- Bonus: exceptions only — never-sold products and orphaned-key sales.
SELECT
    COALESCE(dp.ProductKey, fos.ProductKey) AS ProductKey,
    dp.ProductName,
    fos.SalesOrderNumber,
    fos.SalesAmount,
    CASE
        WHEN fos.ProductKey IS NULL THEN 'Never sold'
        WHEN dp.ProductKey IS NULL THEN 'Orphaned ProductKey'
    END AS ExceptionType
FROM DimProduct AS dp
FULL OUTER JOIN FactOnlineSales AS fos
    ON dp.ProductKey = fos.ProductKey
WHERE dp.ProductKey IS NULL
   OR fos.ProductKey IS NULL
ORDER BY ProductKey;

-- ---------------------------------------------------------------------

-- =====================================================================
-- CASE STUDY: LEFT ANTI JOIN — ContosoRetailDW
-- =====================================================================
-- Business context:
-- Merchandising is planning next season's buy and wants a short list of
-- "dead stock" candidates: products sitting in the catalog that have
-- NEVER sold a single unit online. Anything on this list is a
-- candidate to drop from the next order instead of restocking blind.
--
-- The catch: there's no ANTI JOIN keyword in T-SQL. You build it from
-- a LEFT JOIN plus a WHERE ... IS NULL filter — keep every product
-- (LEFT JOIN), then throw away every row that DID find a match,
-- leaving only the ones that didn't. Two classic traps to avoid:
--   1. Filtering on the wrong side's key. WHERE dp.ProductKey IS NULL
--      checks DimProduct's own primary key — which is never NULL — so
--      that filter would silently return zero rows instead of erroring.
--      You have to check fos.ProductKey (the RIGHT side), since that's
--      the column that's NULL specifically when nothing matched.
--   2. Reaching for NOT IN (SELECT ProductKey FROM FactOnlineSales)
--      instead. It looks equivalent, but if that subquery's result ever
--      contains even one NULL, NOT IN silently returns ZERO rows for
--      the entire query — not an error, just a wrong, empty answer.
--      LEFT JOIN + IS NULL doesn't have that failure mode, which is
--      exactly why it's the standard pattern over NOT IN.
--
-- Your task:
-- Write ONE query that returns every product that has never appeared
-- in FactOnlineSales at all:
--   - ProductKey    (DimProduct)
--   - ProductName   (DimProduct)
--
-- Tables you'll need:
--   DimProduct  LEFT JOIN  FactOnlineSales  on ProductKey
--   (then filter on the FactOnlineSales side being unmatched)
--
-- Bonus (once the base query works):
-- Merchandising also wants to see which categories carry the most dead
-- stock — extend the result with ProductCategoryName so they can sort
-- by category (chain in DimProductSubcategory -> DimProductCategory,
-- same as the INNER JOIN case study at the top of this file).
--
-- Write your query below this line.
-- ---------------------------------------------------------------------

-- =====================================================================
-- CLEAN SOLUTION
-- =====================================================================

-- Base task: products that have never sold online.
SELECT
    dp.ProductKey,
    dp.ProductName
FROM DimProduct AS dp
LEFT JOIN FactOnlineSales AS fos
    ON dp.ProductKey = fos.ProductKey
WHERE fos.ProductKey IS NULL;

-- Bonus: same list, broken out by category for merchandising to sort.
SELECT
    dp.ProductKey,
    dp.ProductName,
    dpc.ProductCategoryName
FROM DimProduct AS dp
INNER JOIN DimProductSubcategory AS dpsc
    ON dp.ProductSubcategoryKey = dpsc.ProductSubcategoryKey
INNER JOIN DimProductCategory AS dpc
    ON dpsc.ProductCategoryKey = dpc.ProductCategoryKey
LEFT JOIN FactOnlineSales AS fos
    ON dp.ProductKey = fos.ProductKey
WHERE fos.ProductKey IS NULL
ORDER BY dpc.ProductCategoryName, dp.ProductName;

-- ---------------------------------------------------------------------

-- =====================================================================
-- CASE STUDY: FULL ANTI JOIN — ContosoRetailDW
-- =====================================================================
-- Business context:
-- Marketing is auditing last quarter's promotions before planning the
-- next batch. They want a single anomalies report with two things on
-- it, and nothing else:
--   - Promotions that were created but NEVER got used in a single
--     online sale (a wasted or misconfigured campaign).
--   - Online sales that reference a PromotionKey that doesn't exist in
--     DimPromotion at all (the same orphaned-key ETL issue you've seen
--     before, this time on promotions instead of products).
-- Anything that matched cleanly — a real promotion that was actually
-- used — should NOT appear. This is the FULL OUTER JOIN idea taken one
-- step further: instead of "everything from both sides," you only want
-- the leftovers from EITHER side — the symmetric difference. There's
-- no ANTI JOIN keyword for this either; you build it from a FULL OUTER
-- JOIN plus a WHERE clause, the same way LEFT ANTI JOIN is built from a
-- LEFT JOIN plus a WHERE clause.
--
-- The catch (read carefully, this one's a trap):
-- Unlike ProductKey, FactOnlineSales.PromotionKey is nullable ON
-- PURPOSE — NULL there just means "no promotion was used on this
-- sale," which is completely normal, not a data problem. A NULL value
-- can never satisfy an ON condition (NULL = anything is never TRUE),
-- so every ordinary non-promotional sale will ALSO show up as an
-- "unmatched" row after the FULL OUTER JOIN — exactly like a real
-- orphaned reference does. If you reuse the plain
-- `WHERE dpr.PromotionKey IS NULL OR fos.PromotionKey IS NULL` filter
-- from the FULL OUTER JOIN case study earlier in this file, you'd
-- wrongly flag every single non-promotional sale as an anomaly. You
-- need to tell "fos.PromotionKey was NULL to begin with (normal)"
-- apart from "fos.PromotionKey had a real value but nothing in
-- DimPromotion matched it (a genuine orphan)."
--
-- Your task:
-- Write ONE query that returns ONLY the two anomaly groups described
-- above (unused promotions, and orphaned promotion references) —
-- nothing that matched cleanly, and none of the ordinary sales that
-- simply didn't use a promotion:
--   - PromotionKey    (from whichever side actually has it)
--   - PromotionName   (DimPromotion: NULL for an orphaned sale)
--   - SalesOrderNumber (FactOnlineSales: NULL for an unused promotion)
--   - AnomalyType     ('Unused Promotion' or 'Orphaned PromotionKey')
--
-- Tables you'll need:
--   DimPromotion  FULL OUTER JOIN  FactOnlineSales  on PromotionKey
--
-- Bonus (once the base query works):
-- Give marketing a one-line summary instead of the full row list: a
-- count of how many anomalies fall into each AnomalyType.
--
-- Write your query below this line.
-- ---------------------------------------------------------------------

-- =====================================================================
-- CLEAN SOLUTION
-- =====================================================================

-- Base task: unused promotions + orphaned promotion references only.
SELECT
    COALESCE(dpr.PromotionKey, fos.PromotionKey) AS PromotionKey,
    dpr.PromotionName,
    fos.SalesOrderNumber,
    CASE
        WHEN dpr.PromotionKey IS NULL THEN 'Orphaned PromotionKey'
        ELSE 'Unused Promotion'
    END AS AnomalyType
FROM DimPromotion AS dpr
FULL OUTER JOIN FactOnlineSales AS fos
    ON dpr.PromotionKey = fos.PromotionKey
WHERE (dpr.PromotionKey IS NULL AND fos.PromotionKey IS NOT NULL)   -- orphaned reference
   OR (dpr.PromotionKey IS NOT NULL AND fos.PromotionKey IS NULL)   -- unused promotion
ORDER BY AnomalyType, PromotionKey;

-- Bonus: one-line count per anomaly type.
SELECT
    CASE
        WHEN dpr.PromotionKey IS NULL THEN 'Orphaned PromotionKey'
        ELSE 'Unused Promotion'
    END AS AnomalyType,
    COUNT(*) AS AnomalyCount
FROM DimPromotion AS dpr
FULL OUTER JOIN FactOnlineSales AS fos
    ON dpr.PromotionKey = fos.PromotionKey
WHERE (dpr.PromotionKey IS NULL AND fos.PromotionKey IS NOT NULL)
   OR (dpr.PromotionKey IS NOT NULL AND fos.PromotionKey IS NULL)
GROUP BY
    CASE
        WHEN dpr.PromotionKey IS NULL THEN 'Orphaned PromotionKey'
        ELSE 'Unused Promotion'
    END;

-- ---------------------------------------------------------------------

-- =====================================================================
-- CASE STUDY: CROSS JOIN — ContosoRetailDW
-- =====================================================================
-- Business context:
-- The promotions team is planning a multi-category winter sale and
-- needs a manual review worksheet before anything goes live: every
-- product category paired with every promotion currently in the
-- system, so a human can sit down and mark which combinations are
-- actually allowed. (Some promotions are brand-specific, or excluded
-- from certain categories by contract — that's business judgment, not
-- something you can derive from the schema, so the worksheet has to
-- show ALL possible pairings for someone to review by hand.)
--
-- The catch: DimProductCategory and DimPromotion have no foreign key
-- relationship at all — there's nothing to put in an ON clause,
-- because the two tables aren't related in the data. That's exactly
-- when CROSS JOIN is the right tool: no matching logic, just every
-- possible pairing between the two sets. Every other JOIN type you've
-- used so far answered "how much of each table to keep" — CROSS JOIN
-- doesn't even ask that question; it just multiplies.
--
-- Your task:
-- Write ONE query using CROSS JOIN that returns every combination of:
--   - ProductCategoryName  (DimProductCategory)
--   - PromotionName        (DimPromotion)
--
-- Tables you'll need:
--   DimProductCategory  CROSS JOIN  DimPromotion
--
-- Hint: if DimProductCategory has 8 rows and DimPromotion has 12, this
-- worksheet will have 8 x 12 = 96 rows — that's the whole point of a
-- Cartesian product. Keep this in mind before ever CROSS JOINing a
-- fact table by accident: crossing two small dimension tables is fine,
-- crossing FactOnlineSales with anything would explode instantly.
--
-- Bonus (once the base query works, and the harder one of the two):
-- After the sale wraps up, ops wants to know which pairings from the
-- worksheet were NEVER actually used together in a real sale — i.e.
-- which category+promotion combos nobody ended up using, as feedback
-- for next time's planning. This is the pattern the lecture called
-- out: CROSS JOIN builds the full scaffold of every possible
-- combination, then you LEFT JOIN real activity onto it and look for
-- the gaps — the same zero-activity trick as the LEFT JOIN and LEFT
-- ANTI JOIN case studies earlier, just starting from a synthetic
-- scaffold instead of an existing table.
--
-- Write your query below this line.
-- ---------------------------------------------------------------------

-- =====================================================================
-- CLEAN SOLUTION
-- =====================================================================

-- Base task: the full review worksheet, every category x every promotion.
SELECT
    dpc.ProductCategoryName,
    dpr.PromotionName
FROM DimProductCategory AS dpc
CROSS JOIN DimPromotion AS dpr;

-- Bonus: scaffold the full worksheet, then LEFT JOIN actual sales
-- activity back onto it and keep only the pairings that never happened.
SELECT
    dpc.ProductCategoryName,
    dpr.PromotionName
FROM DimProductCategory AS dpc
CROSS JOIN DimPromotion AS dpr
LEFT JOIN (
    SELECT DISTINCT
        dpc2.ProductCategoryName,
        dpr2.PromotionName
    FROM FactOnlineSales AS fos
    INNER JOIN DimProduct AS dp2
        ON fos.ProductKey = dp2.ProductKey
    INNER JOIN DimProductSubcategory AS dpsc2
        ON dp2.ProductSubcategoryKey = dpsc2.ProductSubcategoryKey
    INNER JOIN DimProductCategory AS dpc2
        ON dpsc2.ProductCategoryKey = dpc2.ProductCategoryKey
    INNER JOIN DimPromotion AS dpr2
        ON fos.PromotionKey = dpr2.PromotionKey
) AS UsedCombos
    ON dpc.ProductCategoryName = UsedCombos.ProductCategoryName
   AND dpr.PromotionName = UsedCombos.PromotionName
WHERE UsedCombos.ProductCategoryName IS NULL;

-- =====================================================================
-- Final Thought
-- =====================================================================
-- We always start at a specific starting point that maybe customer analysis
-- we need to analyze the customers with their orders and sales amount
-- then we can start with the customer table on the left hand then start
-- left joining the orders table with the proper WHERE clause that enable us
-- to build any type of JOIN we need.

-- =====================================================================
-- CASE STUDY: LEFT JOIN vs INNER JOIN — Multi-Table Customer Analysis
-- =====================================================================
-- Business context:
-- The customer analytics team wants a "Customer 360" snapshot: for
-- EVERY customer, show their name, total number of orders, total
-- revenue, and how many distinct product categories they've bought
-- from — one row per customer, no exceptions.
--
-- The catch: an analyst first built this by chaining INNER JOINs the
-- whole way through the chain — DimCustomer -> FactOnlineSales ->
-- DimProduct -> DimProductSubcategory -> DimProductCategory. Customers
-- started disappearing from the report for TWO different reasons, and
-- it took a while to untangle why:
--   1. Customers who never placed an order vanished — expected, once
--      you think about it: no FactOnlineSales row, so INNER JOIN drops
--      them at the very first join.
--   2. But a customer who HAD ordered — a real, paid order sitting
--      right there in FactOnlineSales — was ALSO missing. Their
--      order's ProductKey happened to be one of the orphaned
--      references (same ETL issue from the INNER JOIN case study
--      earlier), so the row got silently dropped THREE joins deep, at
--      the DimProduct link, long before it ever reached product
--      category. The customer paid real money and still fell out of
--      the report.
--
-- (Illustration only — don't build the real report this way:)
--   SELECT dc.CustomerKey, COUNT(DISTINCT fos.SalesOrderNumber)
--   FROM DimCustomer AS dc
--   INNER JOIN FactOnlineSales AS fos ON dc.CustomerKey = fos.CustomerKey
--   INNER JOIN DimProduct AS dp ON fos.ProductKey = dp.ProductKey
--   GROUP BY dc.CustomerKey;
--   -- Any customer whose only order references a broken ProductKey
--   -- disappears here — not just the order, the WHOLE CUSTOMER.
--
-- This is the lesson behind today's final thought: with a chain of
-- INNER JOINs, ANY broken link anywhere in the chain drops the ENTIRE
-- row — including the one entity you actually care about (the
-- customer) — not just the piece that failed to match. The fix is to
-- pick your anchor (the entity the report is ABOUT — here, the
-- customer), put it on the LEFT, and LEFT JOIN every table after that
-- outward from it, all the way to the end of the chain.
--
-- Your task:
-- Rebuild the report starting from DimCustomer as the anchor, with
-- EVERY join after it also a LEFT JOIN, so a customer never disappears
-- regardless of what's missing or broken further down the chain:
--   - Customer full name              (DimCustomer)
--   - Total number of orders          (COUNT DISTINCT SalesOrderNumber)
--   - Total revenue                   (SUM of SalesAmount)
--   - Distinct product categories bought from (COUNT DISTINCT ProductCategoryName)
--
-- Tables you'll need (LEFT JOIN all the way down, no exceptions):
--   DimCustomer LEFT JOIN FactOnlineSales        on CustomerKey
--               LEFT JOIN DimProduct              on ProductKey
--               LEFT JOIN DimProductSubcategory    on ProductSubcategoryKey
--               LEFT JOIN DimProductCategory       on ProductCategoryKey
--
-- Hint: once you switch to LEFT JOIN for the anchor table, you can't
-- switch back to INNER JOIN partway through the chain — e.g. LEFT
-- JOIN to FactOnlineSales, then INNER JOIN to DimProduct — because
-- that reintroduces the exact same row-dropping bug for any customer
-- whose order has a broken product reference. The chain is only as
-- safe as its weakest link.
--
-- Bonus (once the base query works):
-- Add a CustomerStatus column using CASE WHEN: 'No Orders' for
-- customers with zero orders, 'Active Customer' otherwise — so the
-- report is usable without anyone having to eyeball which rows are 0.
--
-- Write your query below this line.
-- ---------------------------------------------------------------------

-- =====================================================================
-- CLEAN SOLUTION
-- =====================================================================

-- Base task: every customer, LEFT JOINed all the way down the chain.
SELECT
    dc.CustomerKey,
    CONCAT(dc.FirstName, ' ', dc.LastName) AS CustomerName,
    COUNT(DISTINCT fos.SalesOrderNumber) AS TotalOrders,
    COALESCE(SUM(fos.SalesAmount), 0) AS TotalRevenue,
    COUNT(DISTINCT dpc.ProductCategoryName) AS CategoriesPurchased
FROM DimCustomer AS dc
LEFT JOIN FactOnlineSales AS fos
    ON dc.CustomerKey = fos.CustomerKey
LEFT JOIN DimProduct AS dp
    ON fos.ProductKey = dp.ProductKey
LEFT JOIN DimProductSubcategory AS dpsc
    ON dp.ProductSubcategoryKey = dpsc.ProductSubcategoryKey
LEFT JOIN DimProductCategory AS dpc
    ON dpsc.ProductCategoryKey = dpc.ProductCategoryKey
WHERE dc.CustomerType != 'Company'
GROUP BY dc.CustomerKey, dc.FirstName, dc.LastName
ORDER BY TotalRevenue DESC;

-- Bonus: same report, with a CASE WHEN status flag added.
SELECT
    dc.CustomerKey,
    CONCAT(dc.FirstName, ' ', dc.LastName) AS CustomerName,
    COUNT(DISTINCT fos.SalesOrderNumber) AS TotalOrders,
    COALESCE(SUM(fos.SalesAmount), 0) AS TotalRevenue,
    COUNT(DISTINCT dpc.ProductCategoryName) AS CategoriesPurchased,
    CASE
        WHEN COUNT(DISTINCT fos.SalesOrderNumber) = 0 THEN 'No Orders'
        ELSE 'Active Customer'
    END AS CustomerStatus
FROM DimCustomer AS dc
LEFT JOIN FactOnlineSales AS fos
    ON dc.CustomerKey = fos.CustomerKey
LEFT JOIN DimProduct AS dp
    ON fos.ProductKey = dp.ProductKey
LEFT JOIN DimProductSubcategory AS dpsc
    ON dp.ProductSubcategoryKey = dpsc.ProductSubcategoryKey
LEFT JOIN DimProductCategory AS dpc
    ON dpsc.ProductCategoryKey = dpc.ProductCategoryKey
WHERE dc.CustomerType != 'Company'
GROUP BY dc.CustomerKey, dc.FirstName, dc.LastName
ORDER BY TotalRevenue DESC;
