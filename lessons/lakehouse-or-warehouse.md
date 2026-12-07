---
title: Lakehouse or warehouse?
tag: Fabric
date: 2026-12-07
summary: The difference in plain words, and a simple way to choose.
---

![Lakehouse vs warehouse](img/h-lakehouse-warehouse.png)

## Before you start

- You read "OneLake: one copy of your data".

## The idea in plain words

Both a lakehouse and a warehouse store tables in OneLake. They are different in **how you work with them**.

![Lakehouse or warehouse](img/b-lh-wh.png)

| | Lakehouse | Warehouse |
|---|---|---|
| What it stores | Files and tables | Tables only |
| Main language | Python and Spark (notebooks) | T-SQL |
| Edit rows with SQL | Through Spark. The SQL endpoint is read only | Yes, full INSERT, UPDATE, DELETE |
| Good for | Raw and cleaned data | Final tables for reports |

## A simple rule

- If the data is **messy or in files**, start in a **lakehouse**.
- If the people who use it **love SQL** and need clean tables, use a **warehouse**.
- Many projects use **both**: lakehouse for Bronze and Silver, warehouse for Gold. This is what the bank project does.

## Both can talk to each other

You can write one SQL query that reads a lakehouse table and a warehouse table together. The SQL endpoint of a lakehouse lets SQL people read it.

## Steps: make one of each

1. In your workspace click **+ New item**.
2. Pick **Lakehouse**. Name it `lh_demo`. Click **Create**.
3. Click **+ New item** again. Pick **Warehouse**. Name it `wh_demo`. Click **Create**.
4. Open the warehouse. Click **New SQL query** and run: `SELECT 1 AS hello;`
5. Open the lakehouse. In the top right, switch from **Lakehouse** to **SQL analytics endpoint**. You can run SELECT queries there too.

## Words you will hear

| Word | Simple meaning |
|---|---|
| SQL analytics endpoint | A read-only SQL door to a lakehouse. |
| T-SQL | The SQL language of SQL Server. Used in the Fabric warehouse. |
| Spark | The engine that runs Python notebooks on big data. |

## Where you use this in the projects

- [Silver design](https://maktratech.com/#/post/proj-08-silver-design) explains why Silver stays in a lakehouse.
- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) builds Gold in a warehouse.

## Check yourself

Try to answer first. Then open the answer.

??? Which one would you pick for raw CSV files?
A lakehouse. It can hold files.
???

??? Can you run UPDATE with SQL on a lakehouse SQL endpoint?
No. The SQL endpoint is read only. Use Spark, or use a warehouse.
???

??? Can a project use both?
Yes. Many projects use a lakehouse for Bronze and Silver and a warehouse for Gold.
???
