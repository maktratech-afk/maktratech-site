---
title: Cross-database queries and views
tag: Fabric
date: 2026-12-07
summary: Join a lakehouse and a warehouse in one query, and hide the details behind a view.
---

## Before you start

- A lakehouse and a warehouse in the same workspace (see "Lakehouse or warehouse?").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

In Fabric you can write **one SQL query** that reads from a lakehouse and a warehouse at the same time. You use a **three-part name**: `item.schema.table`.

## Steps: join across items

1. Open your **warehouse** and click **New SQL query**.
2. In the left explorer, click **+ Warehouses** (or the add button) and add your **lakehouse's SQL endpoint**. Both now show in the explorer.
3. Run:

```sql
SELECT c.name, SUM(s.amount) AS total
FROM wh_gold.dbo.fact_sales      AS s
JOIN lh_silver.dbo.customers_clean AS c
  ON c.customer_id = s.customer_id
GROUP BY c.name;
```

You can also write a view in the warehouse that uses the lakehouse table:

```sql
CREATE VIEW dbo.v_sales_by_customer AS
SELECT c.name, SUM(s.amount) AS total
FROM wh_gold.dbo.fact_sales AS s
JOIN lh_silver.dbo.customers_clean AS c ON c.customer_id = s.customer_id
GROUP BY c.name;
```

## Why make views

- People ask one simple name: `v_sales_by_customer`.
- You can change the SQL inside later and nobody notices.
- You can give people access to the view and **not** the tables below it (see "Row-level and column-level security").

## Across workspaces

A query across two workspaces is not as direct. The usual way is to make a **shortcut** in your lakehouse that points to the other workspace's table. Then you read it like a local table.

## Good habits

- Name views with a prefix, like `v_`.
- Keep business rules in **one place**, either the view or the model, not both.
- Do not stack views ten levels deep. They become slow and hard to debug.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Three-part name | item.schema.table, like wh_gold.dbo.fact_sales. |
| View | A saved query that acts like a table. |
| Shortcut | A pointer to a table in another place. |

## Where you use this in the projects

- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) reads Silver in a lakehouse and writes Gold in a warehouse.

## Check yourself

Try to answer first. Then open the answer.

??? How do you name a table in another item?
With a three-part name: item.schema.table.
???

??? Why create a view?
To give people one simple name and to hide the details below it.
???

??? How do you read a table from another workspace?
Create a shortcut to it in your lakehouse.
???
