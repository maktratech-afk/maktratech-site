---
title: Star schema for Power BI
tag: Power BI
date: 2026-12-07
summary: Fact and dimension tables in simple words, and why a star is the best shape for reports.
---

![A star schema](img/h-star-schema.png)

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

## Snowflake schema

A **snowflake** is a star where the dimensions are **split into smaller tables**. For example, `dim_product` points to `dim_category`, and `dim_store` points to `dim_city`.

![Star and snowflake side by side](img/b-snowflake.png)

| | Star | Snowflake |
|---|---|---|
| Dimensions | One flat table each | Split into several linked tables |
| Joins needed | Fewer | More |
| Repeated text | Some (a category name repeats) | Less |
| Speed in Power BI | Faster | A bit slower |
| Easy to understand | Yes | Harder |

**Simple advice:** in Power BI, **choose the star**. Power BI is built for it. If your source data is a snowflake, join the small tables together (in SQL or Power Query) so the model becomes a star again. This is called **flattening** a dimension.

## Galaxy schema (fact constellation)

Real projects have more than one fact table. Payments and claims are two different business processes. A **galaxy** has **many fact tables that share the same dimensions**, like `dim_customer` and `dim_date`.

![Two facts sharing dimensions](img/b-galaxy.png)

Shared dimensions are called **conformed dimensions**. They mean "customer" is the same in every report. The bank project is a galaxy: five facts and six shared dimensions.

> Tip: never join two fact tables to each other. Link each fact to the dimensions, and let the dimensions connect them.

## One flat table

Some people put everything into **one wide table**.

![One flat table](img/b-flat.png)

It is quick for a tiny report. But names repeat on every row, the table becomes huge, and one fix means changing many rows. Use it only for small, quick work.

## Which one should I use?

| Situation | Pick |
|---|---|
| A normal Power BI report | **Star** |
| Source data is already split into many small tables | Flatten it into a star |
| Many business processes in one model | **Galaxy** (many stars) |
| A tiny one-off report | One flat table is fine |
| A database that must avoid repeated data (not for reports) | Normalised (3NF) or snowflake |

## Steps: turn a snowflake into a star

1. Find the small table, for example `dim_category` (`category_key`, `category_name`).
2. In SQL, join it into the product dimension:

```sql
SELECT p.product_key, p.product_name, c.category_name
FROM dim_product p
LEFT JOIN dim_category c ON c.category_key = p.category_key;
```

3. Save the result as the new `dim_product`.
4. Load only this table into Power BI. Leave `dim_category` out.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Grain | What one row in the fact table means. |
| Surrogate key | A key made for the warehouse, like 1, 2, 3. |
| Fact | A table of events with numbers. |
| Dimension | A table that describes things. |
| Snowflake | A star whose dimensions are split into smaller tables. |
| Galaxy | Many fact tables that share the same dimensions. |
| Conformed dimension | One dimension used by many facts, same meaning everywhere. |
| Flattening | Joining small tables into one dimension. |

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

??? What is the difference between a star and a snowflake?
In a star each dimension is one flat table. In a snowflake the dimensions are split into smaller linked tables.
???

??? Which one is better for Power BI?
The star. It has fewer joins and is faster and easier to understand.
???

??? What is a galaxy schema?
Many fact tables that share the same dimensions, such as payments and claims both using dim_customer.
???
