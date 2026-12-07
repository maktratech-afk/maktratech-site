---
title: Fabric Data Warehouse basics
tag: Fabric
date: 2026-12-07
summary: Create a warehouse, make a table, load rows and run a query with T-SQL.
---

## Before you start

- A workspace on a Fabric capacity.
- You know a little SQL (SELECT and WHERE).

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

The Fabric **warehouse** works like a SQL Server database. You write **T-SQL**. It is the best place for the final **Gold** tables that reports read.

## Steps: make a warehouse

1. In your workspace click **+ New item**, then **Warehouse**.
2. Name it `wh_demo`. Click **Create**.
3. Click **New SQL query** at the top.

## Steps: make a table and add rows

Paste this into the query window and click **Run**:

```sql
CREATE TABLE dbo.dim_customer (
    customer_key INT,
    name         VARCHAR(100),
    country      VARCHAR(50)
);

INSERT INTO dbo.dim_customer VALUES
 (1, 'Anil', 'Singapore'),
 (2, 'Mei',  'Singapore'),
 (3, 'Ravi', 'India');

SELECT * FROM dbo.dim_customer;
```

You should see three rows.

## Steps: read a lakehouse table from the warehouse

If your lakehouse is `lh_silver` and has a table `customers_clean`, run:

```sql
SELECT * FROM lh_silver.dbo.customers_clean;
```

This is called a **cross-database query**. Both items must be in the same workspace.

## Load a lot of rows

For big loads use `COPY INTO` to read files, or a pipeline Copy activity with the warehouse as destination. Do not insert thousands of rows one by one.

## Things that are different from SQL Server

- Primary and foreign keys can be declared, but they are **not enforced** (they are for documentation and tools).
- A few T-SQL features are missing. Check the official list when you move old code.

## Words you will hear

| Word | Simple meaning |
|---|---|
| T-SQL | The SQL language used by SQL Server and the Fabric warehouse. |
| dbo | The default schema name. |
| COPY INTO | The command to load files fast. |
| Cross-database query | One query that reads from two items. |

## Where you use this in the projects

- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) builds twelve Gold tables in a warehouse.

## Check yourself

Try to answer first. Then open the answer.

??? What language does the warehouse use?
T-SQL.
???

??? How do you read a lakehouse table from a warehouse?
Use the three-part name: lakehouse.schema.table, in the same workspace.
???

??? How should you load a lot of rows?
Use COPY INTO or a pipeline Copy activity. Not one INSERT at a time.
???
