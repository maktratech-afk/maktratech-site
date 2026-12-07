---
title: Relationships and cardinality
tag: Power BI
date: 2026-12-07
summary: How tables connect in Power BI, what one-to-many means, and how filters flow.
---

## Before you start

- You read "Star schema for Power BI".
- A model with at least two tables loaded.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **relationship** is a line between two tables. It tells Power BI: "this column here matches that column there". **Cardinality** says how many rows match on each side.

![One-to-many](img/b-cardinality.png)

The most common type is **one-to-many**. One customer (the 1 side, a dimension) can have many sales (the many side, a fact).

## Filter direction

A filter flows **from the 1 side to the many side**. When you click "Singapore" in a slicer that uses `dim_customer`, only the sales rows of Singapore customers stay. Keep the default: **single direction**. It is faster and avoids confusing numbers.

## Steps: create a relationship

1. In Power BI Desktop click **Model view** (the third icon on the left).
2. You see your tables as boxes.
3. Drag `customer_key` from `fact_sales` onto `customer_key` in `dim_customer`.
4. A line appears. Double-click it.
5. Check: **Cardinality** = **Many to one (*:1)** and **Cross-filter direction** = **Single**. Click **OK**.

## Check it works

1. Go to **Report view**.
2. Make a table visual with `dim_customer[city]` and `fact_sales[amount]`.
3. Each city shows a total. If every city shows the **same total**, the relationship is missing or wrong.

## Common problems

| Problem | Why | Fix |
|---|---|---|
| Same number in every row | No relationship | Create it in Model view |
| Numbers too big | Duplicate keys on the 1 side | Make the dimension key unique |
| A grey dotted line | Inactive relationship | Make it active, or use a measure that turns it on |

## Words you will hear

| Word | Simple meaning |
|---|---|
| Cardinality | How many rows match on each side: one-to-many, many-to-many. |
| Cross-filter direction | Which way a filter travels along the line. |
| Active | The relationship Power BI uses by default. |
| Key | A column used to match rows. |

## Where you use this in the projects

- [Gold model and report](https://maktratech.com/#/post/proj-11-gold-model-report) sets up the relationships for the bank model.

## Check yourself

Try to answer first. Then open the answer.

??? What is one-to-many?
One row on the dimension side matches many rows on the fact side.
???

??? Which way does a filter flow in a star schema?
From the dimension (1 side) to the fact (many side).
???

??? Every row shows the same total. What is wrong?
Most likely there is no relationship between the tables.
???
