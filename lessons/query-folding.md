---
title: Query folding
tag: Power BI
date: 2026-12-07
summary: Let the database do the work: why some steps are fast and some are slow.
---

## Before you start

- You can open Power Query and see the Applied Steps.
- A database as the source (SQL Server, Azure SQL, Fabric warehouse).

## The idea in plain words

When your steps can be turned into **one SQL query** and sent to the database, this is called **query folding**. The database does the work, and only the small result comes to Power BI. When a step cannot fold, Power Query must **download everything first** and work on it itself. That is much slower.

## Steps: check if a step folds

1. In Power Query, right-click a step in **Applied Steps**.
2. Look at **View Native Query**.
   - If it is **clickable**, the step folds. A SQL window opens.
   - If it is **grey**, folding stopped at or before this step.
3. Click through the steps from the top to find the first grey one. That is the one that broke folding.

## What usually folds

- Filter rows, choose columns, rename columns
- Group by and simple sums
- Merge (join) of tables from the same source
- Sort (often)

## What often breaks folding

- Adding an **index column**
- A **custom column** with a function SQL does not understand
- **Pivot or unpivot** on some sources
- Merging tables from **two different sources**
- Changing a step to use **parameters** in the wrong way
- Using `Table.Buffer`

## Fixes

1. **Move folding steps first.** Put filters and column choices at the top, and the non-folding steps at the end.
2. **Do the hard step in the database.** Make a **view** in SQL and load the view.
3. **Use a native query** (SQL you write) for the source, then keep the rest simple.

## Why it matters

| With folding | Without folding |
|---|---|
| Database filters 100 million rows to 10,000 | Power BI downloads 100 million rows |
| Refresh takes seconds | Refresh takes an hour |
| **Incremental refresh works** | **Incremental refresh may not work or be slow** |

## Words you will hear

| Word | Simple meaning |
|---|---|
| Query folding | Power Query sends your steps to the source as one query. |
| Native query | SQL you write yourself. |
| View | A saved query in the database. |

## Check yourself

Try to answer first. Then open the answer.

??? How do you check if a step folds?
Right-click the step and see if View Native Query is clickable.
???

??? Why do filters go first?
They fold, so the database sends only the rows you need.
???

??? Which feature depends on folding for best results?
Incremental refresh.
???
