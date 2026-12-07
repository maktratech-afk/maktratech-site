---
title: Star schema for Power BI
tag: Power BI
date: 2026-12-07
summary: Fact and dimension tables in simple words, and why a star is the best shape for reports.
---

## Before you start

- You know what a table, a row and a column are.

## The idea in plain words

A **star schema** is a way to arrange tables so reports are fast and easy to build. It has one big **fact** table in the middle, and small **dimension** tables around it. The picture looks like a star.

![Star schema](img/b-star.png)

| | Fact table | Dimension table |
|---|---|---|
| What it holds | Events and numbers (sales, payments) | Descriptions (customer, product, date) |
| How big | Very many rows | Few rows |
| Example columns | amount, quantity, date_key | name, city, category |
| Question it answers | How much? How many? | Who? What? Where? When? |

## A small example

`fact_sales` has one row per sale:

| sale_id | date_key | customer_key | amount |
|---|---|---|---|
| 1 | 20261201 | 1 | 100 |
| 2 | 20261201 | 2 | 250 |

`dim_customer` has one row per customer:

| customer_key | name | city |
|---|---|---|
| 1 | Anil | Singapore |
| 2 | Mei | Singapore |

To see sales by city, Power BI links `customer_key` in the fact table to `customer_key` in the dimension.

## Why a star and not one big table?

- **Faster.** Dimensions are small.
- **Less repeating.** A customer name is stored once, not on every sale.
- **Easy for DAX.** Filters flow from dimensions to the fact in a simple way.

## Rules to remember

1. One fact table per business process (sales, payments, claims).
2. Facts hold keys and numbers. Dimensions hold words.
3. Add a **date table**. Do not use the date column of the fact for grouping.
4. Use whole-number keys. They are small and fast.
5. Decide the **grain** first: what does one row of the fact mean?

## Words you will hear

| Word | Simple meaning |
|---|---|
| Grain | What one row in the fact table means. |
| Surrogate key | A key made for the warehouse, like 1, 2, 3. |
| Fact | A table of events with numbers. |
| Dimension | A table that describes things. |

## Where you use this in the projects

- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) builds six dimensions and five facts for the bank.
- The Azure project builds a star schema too: [Databricks Gold](https://maktratech.com/#/post/az-15-databricks-gold).

## Check yourself

Try to answer first. Then open the answer.

??? What is in a fact table?
Events and numbers, plus keys that link to dimensions.
???

??? What does grain mean?
What one row of the fact table stands for, like one payment.
???

??? Why is a star faster than one huge table?
Dimensions are small and the model repeats less data, so filters and scans are cheaper.
???
