# SQL Joins — Lecture Plan (Two Sessions)

**Audience:** students who already know DDL/DML and the "big six" clauses (SELECT, FROM, WHERE, GROUP BY, HAVING, ORDER BY).
**Materials needed:**
- The interactive "Join Atlas" HTML lesson (map + concept/simulate/example/check tabs)
- `contoso-joins-examples.sql` (schema + 7 worked examples) — projected live, run query-by-query
- `contoso-joins-assignment.md` — handed out at the end of Session B
- `contoso-joins-answer-key.sql` — instructor only, not distributed

**Format note:** both sessions follow the same four-beat rhythm per join type — *state the question it answers → show the Venn → run the live query → have students predict the row count before revealing it.* Use the HTML tool's Simulate tab as the "reveal" moment; it's more convincing than a static result table because students watch the matching happen row by row.

---

## Session A — The Core Four (INNER, LEFT, RIGHT, FULL OUTER)

**Duration:** ~75 minutes
**Objective:** by the end of this session, students should be able to look at a business question and correctly identify whether it needs "only the matches," "everything on one side," or "everything from both," and explain the difference between LEFT and RIGHT without having to think hard about it.

| Time | Segment | What happens |
|---|---|---|
| 0:00–0:05 | Opener | Pose the question cold, no SQL yet: "I have a Customers table and an Orders table. I want a list of every customer, including the ones who've never ordered. Why won't a plain `SELECT * FROM Customers, Orders WHERE ...` give me that?" Let a couple of students take a guess. Don't resolve it yet — just plant the itch. |
| 0:05–0:10 | Recap | One slide: the big six clauses answer "what to compute," JOINs answer "how should two tables meet." Show the Contoso schema diagram (7 tables) so students know what they're about to query. |
| 0:10–0:22 | INNER JOIN | Concept + Venn (map tool). Run example 3.1 live. Before executing, ask: "15 rows in FactSales — how many will come back?" Reveal via Simulate tab. Land the key point: INNER JOIN silently drops rows, which is dangerous when you don't expect it. |
| 0:22–0:34 | LEFT JOIN | Concept + Venn. Run example 3.2. Predict-then-reveal on Contoso Summit (the store with zero sales). This is the one that needs the most repetition — have students verbalize "keep everything on the left, NULL-pad the right" back to you before moving on. |
| 0:34–0:44 | RIGHT JOIN | Frame it explicitly as "the same idea, mirrored" rather than a new concept. Run example 3.3. Make the point directly: most working analysts just swap table order and use LEFT JOIN instead — RIGHT JOIN is worth recognizing more than reaching for. |
| 0:44–0:57 | FULL OUTER JOIN | Concept + Venn. Run example 3.4 and pause on the NULL pattern on *both* sides in the same result. This is the first time students see a query where a single row can be "missing" data from either direction — worth slowing down here. |
| 0:57–1:07 | Synthesis | Put all four Venn diagrams on screen at once. Ask students, in pairs, to sort the four questions from the opener-style prompts by which join answers each one. This is the moment where LEFT vs. RIGHT vs. FULL actually clicks for most people — it's comparative, not additive. |
| 1:07–1:15 | Checkpoint | Students open the HTML tool individually and complete the Quick Check tab for all four types covered today. Walk the room; use wrong answers as talking points, not corrections shouted across the room. |

**Common misconceptions to watch for:**
- Treating LEFT JOIN as "only rows that exist on the left" instead of "every row on the left, period." (They'll conflate it with a WHERE filter.)
- Assuming RIGHT JOIN and swapping the FROM/JOIN table order in a LEFT JOIN produce different results — worth showing they're identical, just to kill the anxiety around RIGHT JOIN.
- Forgetting that FULL OUTER JOIN needs the ON condition to actually generate NULLs on both sides — if the join key never truly diverges, FULL OUTER JOIN degrades to look just like INNER JOIN and the point is lost. (Contoso's orphan ProductKey and never-sold products are specifically there to prevent this.)

---

## Session B — The Specialists (LEFT ANTI, SELF, CROSS) + Assignment Launch

**Duration:** ~70 minutes
**Objective:** students should leave knowing that ANTI, SELF, and CROSS aren't three random extra topics — each solves one specific, common real-world problem, and they should be able to name which problem.

| Time | Segment | What happens |
|---|---|---|
| 0:00–0:05 | Opener | Callback: "Session A was about how much of each table to keep. Today's three joins are each built to answer one very specific question." Write the three questions on the board before naming the join types: *"Who's missing entirely?" / "How does a row relate to another row in its own table?" / "What are all the possible combinations?"* |
| 0:05–0:18 | LEFT ANTI JOIN | Concept: it's not a keyword, it's LEFT JOIN + `WHERE ... IS NULL`. Run example 3.5. This is a good moment to have students write the query themselves first (customers who never purchased), then compare to the projected version, since it's assembled from parts they already know rather than new syntax. |
| 0:18–0:33 | SELF JOIN | Concept: same table, aliased twice, treated as if it were two tables. Run example 3.6 (employee/manager). Draw the actual org chart on the board from the DimEmployee data before writing any SQL — the aliasing (`e` / `m`) makes a lot more sense once students can see which physical rows are playing which role. |
| 0:33–0:48 | CROSS JOIN | Concept: no join condition, full Cartesian product. Run example 3.7 live and let the row count (27) surprise them a little — that's the point. Tie it back to the practical use case explicitly: "you'll almost never want CROSS JOIN as your final answer, but it's how you build a scaffold you then LEFT JOIN real data onto, to catch the zero-activity gaps LEFT JOIN alone can't find on its own." |
| 0:48–0:58 | Synthesis | Revisit the three opener questions from the board and have students match each to its join, then explain in their own words why a plain LEFT or INNER JOIN wouldn't do the same job. |
| 0:58–1:05 | Checkpoint | Quick Check tab for the remaining three types in the HTML tool. |
| 1:05–1:10 | Assignment launch | Hand out `contoso-joins-assignment.md`. Walk through exercise 1a together as a model of the expected format (query + one-sentence justification). Point out explicitly that the justification sentence is graded, not just the query — this is what keeps the assignment from being copy-paste-able from a syntax cheat sheet. |

**Common misconceptions to watch for:**
- Writing the anti-join filter as `WHERE f.SalesKey = NULL` instead of `IS NULL` — a classic and instructive mistake, since `= NULL` silently returns nothing rather than erroring. Worth triggering this on purpose once so students see it fail.
- In the self join, aliasing both sides but then referencing an unaliased column name — SQL Server will throw an ambiguous column error, which is actually a useful teaching moment about why aliases exist at all.
- Assuming CROSS JOIN "matches" rows somehow — reinforce that there is no matching logic whatsoever, it's pure multiplication.

---

## Assessment overview

The assignment (`contoso-joins-assignment.md`) has 14 exercises, two per join type, escalating in each pair from a direct application to one that layers in an aggregate, a `CASE` expression, a filter, or a self-referential inequality. Grading weights the one-sentence justification as heavily as the query result, specifically to catch students who pattern-match syntax without understanding which problem each join solves — which is the actual skill this whole unit is building toward.
