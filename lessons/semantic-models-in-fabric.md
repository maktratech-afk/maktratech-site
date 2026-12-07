---
title: Semantic models in Fabric
tag: Fabric
date: 2026-12-07
summary: What a semantic model is, why reports need one, and how to create one from your tables.
---

![Semantic model between data and reports](img/h-semantic-model.png)

## Before you start

- Gold tables in a warehouse or lakehouse.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **semantic model** sits between your tables and your reports. It knows three things: which tables you use, how they connect (**relationships**), and how to calculate numbers (**measures**), like Total Sales.

![What a semantic model is](img/b-semantic.png)

You build the numbers **once** in the model. Then every report, every Excel sheet and every data agent gives the **same answer**.

## Steps: make a semantic model from a warehouse

1. Open your warehouse.
2. At the top click **New semantic model**.
3. Give it a name, like `sm_demo`.
4. Tick the tables you want. Click **Confirm**.
5. Open the model. Click **Open data model** (or switch to **Model view**).
6. You will see boxes (tables) and lines (relationships). Check that each line connects the **key** columns.

## Steps: add a measure

1. Click the fact table (for example `fact_sales`).
2. Click **New measure**.
3. Type: `Total Sales = SUM(fact_sales[amount])`
4. Press Enter.

Now `Total Sales` can be used in any report.

## Storage modes in one minute

| Mode | What it does | When |
|---|---|---|
| Import | Copies data into the model | Small and medium data, very fast |
| DirectQuery | Asks the source every time | Always fresh, but slower |
| Direct Lake | Reads the Delta files in OneLake directly | Fabric: fast and fresh with no copy |

For Fabric, **Direct Lake** is usually the best start.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Measure | A calculation like Total Sales. |
| Relationship | A link between two tables. |
| Direct Lake | Reads OneLake files directly. No refresh copy. |
| DAX | The formula language of Power BI measures. |

## Where you use this in the projects

- [Gold model and report](https://maktratech.com/#/post/proj-11-gold-model-report) builds the model for the bank.
- [Power BI build](https://maktratech.com/#/post/proj-12-powerbi-build) makes the report.

## Check yourself

Try to answer first. Then open the answer.

??? Why make measures in the model and not in each report?
So everyone gets the same answer, and you only fix a formula once.
???

??? Which storage mode reads OneLake files directly?
Direct Lake.
???

??? What is a relationship?
A link between two tables, usually on a key column.
???
