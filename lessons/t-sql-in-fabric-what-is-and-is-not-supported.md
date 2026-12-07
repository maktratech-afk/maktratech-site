---
title: T-SQL in Fabric: what is and is not supported
tag: Fabric
date: 2026-12-07
summary: What works in the Fabric warehouse, what is different, and how to check a feature.
---

## Before you start

- You made a warehouse (see "Fabric Data Warehouse basics").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

The Fabric warehouse speaks **T-SQL**, the language of SQL Server. Most of what you know works. But it is not a copy of SQL Server. It is a new engine that stores data as Delta/Parquet in OneLake. Some old features are missing and some behave in a new way.

## What works well

- `SELECT`, joins, `GROUP BY`, window functions, CTEs
- `CREATE TABLE`, `CREATE VIEW`, `CREATE SCHEMA`
- `INSERT`, `UPDATE`, `DELETE`
- `CREATE TABLE AS SELECT` (CTAS) and `SELECT INTO`
- Stored procedures and user-defined functions (many kinds)
- Temporary tables
- Cross-database queries in the same workspace

## What is different

| Topic | In Fabric warehouse |
|---|---|
| Primary key, foreign key, unique | You can declare them, but they are **NOT ENFORCED**. They are a hint for tools. You must keep the data clean yourself |
| Indexes | You do not make or tune them. The engine manages storage |
| Table types | All tables are columnar (Delta/Parquet) |
| Transactions | Supported with snapshot isolation |
| Some data types | A few old types (like `text`, `ntext`, `image`, `xml`) are not supported. Use `varchar(max)` and so on |

## What may be missing

The list changes with each month. Examples of things that have been missing or limited at times: some `MERGE` options, certain table hints, triggers, cursors, and some system views. Do not trust a list in a lesson, including this one.

## How to check a feature

1. Search Microsoft Learn for **"T-SQL surface area Fabric Data Warehouse"**.
2. Read the table of supported and unsupported commands.
3. Test the exact statement in a small warehouse before you promise it to a client.

## Rewrite examples

| Old habit | Fabric way |
|---|---|
| Rely on a primary key to stop duplicates | Check for duplicates in your load and test it |
| Create an index for speed | Keep tables clean, avoid tiny inserts, load in bulk |
| Insert many rows one at a time | Use `COPY INTO` or a pipeline |
| Use a cursor row by row | Write a set-based query |

## Words you will hear

| Word | Simple meaning |
|---|---|
| Surface area | The list of commands and features that work. |
| CTAS | CREATE TABLE AS SELECT. Makes a table from a query. |
| NOT ENFORCED | Declared, but the engine does not check it. |

## Check yourself

Try to answer first. Then open the answer.

??? Are primary keys enforced in the Fabric warehouse?
No. You can declare them, but they are NOT ENFORCED.
???

??? Where can you check what is supported?
The Microsoft Learn page on the T-SQL surface area of the Fabric warehouse.
???

??? How should you load many rows?
Use COPY INTO or a pipeline, not one INSERT at a time.
???
