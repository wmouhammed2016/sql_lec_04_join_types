# SQL Joins — Practice Assignment

**Schema:** Contoso Retail (slice) — run `contoso-joins-examples.sql` first to build the tables and load the data.
**Engine:** SQL Server (T-SQL)

## Before you start

- Every table and column you need is in `contoso-joins-examples.sql`. Look at the schema comments at the top of that file before writing any query — in particular, note that `FactSales.ProductKey` has **no foreign key constraint**, which is deliberate (see the comment in the schema).
- For each exercise, write **one SQL query** that answers the business question.
- Underneath each query, write **one sentence** naming which join type you used and *why that one* — not just "it worked," but what about the question told you to reach for that specific join. This is the part that's actually being graded for understanding, not just the SQL syntax.
- Run your query and paste the actual row count you got. If it doesn't match your own expectation, that's worth investigating before you move on — most join mistakes show up as a row count that's too high or too low.

## Submission format

Submit a single `.sql` file with all 14 answers, each preceded by a comment header (`-- 1a`, `-- 1b`, etc.) and your one-sentence justification as a comment directly below the query.

---

## 1. INNER JOIN

**1a.** Finance wants a clean sales log: every sale together with its product name and category name — but only for sales where the product can still be found in the catalog.

**1b.** The sales director wants total revenue broken down by product category, counting only sales tied to a product that actually exists in the catalog today.

---

## 2. LEFT JOIN

**2a.** List every store together with its total number of sales transactions — including any brand-new store that hasn't sold anything yet.

**2b.** HR wants a roster of every employee together with how many sales they've personally closed, including employees who haven't recorded a single sale.

---

## 3. RIGHT JOIN

**3a.** A data engineer is validating the sales table. Pull every sales row together with its product name where available — keep every sale even if the product reference turns out to be broken.

**3b.** Extend that validation: for every sale, add a column that flags whether its product reference is `'OK'` or `'MISSING'`, keeping every sale in the output either way.

---

## 4. FULL OUTER JOIN

**4a.** Operations needs a full reconciliation between the product catalog and the sales log: show every product (even ones never sold) and every sale (even ones referencing a product that no longer exists), in a single result set.

**4b.** From that same reconciliation, narrow the output down to just the mismatches — products that were never sold, and sales that reference a missing product. Nothing else should appear in the result.

---

## 5. LEFT ANTI JOIN

*(Reminder: there's no `ANTI JOIN` keyword — build this from a `LEFT JOIN` plus a `WHERE ... IS NULL` filter.)*

**5a.** Customer success wants a win-back list: every customer who has never made a single purchase.

**5b.** The catalog team wants the equivalent list for products: which products have never been sold at all?

---

## 6. SELF JOIN

**6a.** HR wants a simple two-column org chart export: every employee's name next to their direct manager's name. The VP at the top of the org chart should still appear, with a blank/NULL manager.

**6b.** Go one step further: list every pair of employees who report to the same direct manager (their "peers"). Each pair should appear only once — don't show a person paired with themselves, and don't show the same pair twice in reverse order.

---

## 7. CROSS JOIN

**7a.** Merchandising is planning a flash sale and wants a starter worksheet: every product paired with every active promotion, so the team can manually mark which combinations are actually allowed.

**7b.** Trim that same worksheet down to just the Accessories category, still paired with every promotion.

---

## A note on grading

Each exercise is checked on two things: **does the query return the correct rows**, and **does your one-line justification correctly name the join mechanism you relied on** (matching rows only vs. keeping everything on one side vs. keeping everything from both vs. no matching condition at all vs. a table meeting itself). Getting the right answer with the wrong reasoning written underneath is a sign to go back and re-read the Concept tab for that join type before the next assignment.
