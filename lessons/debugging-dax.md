---
title: Debugging DAX
tag: Power BI
date: 2026-12-07
summary: Find out why a number is wrong, step by step, with variables and DAX query view.
---

## Before you start

- You can write a measure with CALCULATE.

## The idea in plain words

A wrong number is almost always one of three things: the **wrong filter**, a **broken relationship**, or **bad data**. Check them in that order.

## Step 1: put the pieces on screen

1. Add a **table** visual with a few columns (customer, month).
2. Add your measure and its **parts** as separate measures. For example if `Margin % = DIVIDE([Profit],[Sales])`, add `[Profit]` and `[Sales]` next to it.
3. Look. Which part is wrong?

## Step 2: use variables

Variables with `VAR` make the formula easy to read and let you return the middle result:

```text
Margin % =
VAR s = [Total Sales]
VAR p = [Total Profit]
RETURN
    DIVIDE ( p, s )
```

To debug, **temporarily** change the last line to `RETURN s` or `RETURN p` and see which is wrong.

## Step 3: use DAX query view

1. Click the **DAX query view** icon on the left of Power BI Desktop.
2. Type a query and press **Run**:

```text
EVALUATE
SUMMARIZECOLUMNS (
    dim_customer[country],
    "Sales", [Total Sales],
    "Rows", COUNTROWS ( fact_sales )
)
```

3. You see a plain table. Compare to your report.

## Step 4: check the model

| Check | How |
|---|---|
| Is there a relationship? | Model view, look for the line |
| Is it the right way (one to many)? | Double-click the line |
| Are there duplicate keys on the one side? | `EVALUATE FILTER(SUMMARIZE(dim_customer, dim_customer[customer_key], "n", COUNTROWS(dim_customer)), [n] > 1)` |
| Are there blank keys on the fact? | Add a table visual and look for **(Blank)** |
| Is a date table marked? | Table tools |

## Step 5: check the data

Compare the total with the **source** system, for example SQL: `SELECT SUM(amount) FROM fact_sales`.

## Common reasons a total is wrong

- A many-to-many link that duplicates rows.
- The slicer is on a column in a table that is **not related** to the fact.
- A measure adds **average of averages** instead of total over total.
- Text numbers that load as zero.

## Habits

- Test measures on a **small, known** example first.
- Write a short comment: `// what this measure means`.
- Keep a list of "known numbers" like last month's total, to compare.

## Words you will hear

| Word | Simple meaning |
|---|---|
| VAR | A named value inside a measure. |
| EVALUATE | Starts a DAX query that returns a table. |
| DAX query view | A screen in Desktop to run DAX queries. |

## Check yourself

Try to answer first. Then open the answer.

??? What three things usually make a number wrong?
The wrong filter, a broken relationship, or bad data.
???

??? How do you look at the middle result of a measure?
Use VAR and temporarily RETURN the variable.
???

??? Where do you run EVALUATE queries?
DAX query view in Power BI Desktop.
???
