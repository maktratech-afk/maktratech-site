---
title: Row context and filter context
tag: Power BI
date: 2026-12-07
summary: The two ideas behind every DAX formula, with small tables you can follow by hand.
---

![Filter context](img/h-filter-context.png)

## Before you start

- You can write a measure like SUM (see "Measures vs calculated columns").

## The idea in plain words

DAX answers depend on **where** the formula is worked out. There are two kinds of "where".

![Filter context](img/b-filter-context.png)

### Filter context: "which rows are visible"

Every number on a report is worked out with some filters on: a slicer, a row of a matrix, a filter on the page. Together these are the **filter context**.

Table `fact_sales`:

| name | country | amount |
|---|---|---|
| Anil | Singapore | 100 |
| Mei | Singapore | 250 |
| Ravi | India | 300 |
| Lee | India | 50 |

Measure: `Total Sales = SUM(fact_sales[amount])`

- No filter: **700**.
- Slicer `country = India`: only Ravi and Lee are visible. Result: **350**.
- A matrix row for Singapore: **350**. For India: **350**.

The same measure gives a different answer because the **filter context** is different.

### Row context: "the current row"

A **calculated column** goes **row by row**. In each row, the formula knows that row.

```text
Amount With Tax = fact_sales[amount] * 1.09
```

Row 1 uses 100, row 2 uses 250, and so on. This is **row context**.

## Iterators: row context inside a measure

Functions that end in **X** (SUMX, AVERAGEX, MAXX) create a row context inside a measure. They go through a table row by row, do a calculation, then add up.

```text
Total With Tax = SUMX ( fact_sales, fact_sales[amount] * 1.09 )
```

## Filter flows from dimensions to facts

With a star schema, a filter on `dim_customer[city]` flows along the relationship to `fact_sales` and keeps only matching rows. This is why a good model makes DAX easy.

## Steps to practise

1. Load the small table above into Power BI (type it with **Enter data**).
2. Make the measure `Total Sales`.
3. Add a **card** and a **slicer** on `country`. Click Singapore, India, and none. See the card change.
4. Add a **table** visual with `name` and `Total Sales`. Each row shows its own amount. Why? Because each row of the visual adds a filter on `name`.

## The key sentence

**A measure is worked out once for every cell of your report, each time with its own filter context.**

## Words you will hear

| Word | Simple meaning |
|---|---|
| Filter context | The filters active when a number is worked out. |
| Row context | The current row, while going through a table row by row. |
| Iterator | A function like SUMX that goes row by row. |

## Check yourself

Try to answer first. Then open the answer.

??? What decides the value of a measure in a matrix cell?
The filter context of that cell: its row, column, slicers and filters.
???

??? What creates a row context in a measure?
An iterator function such as SUMX.
???

??? Which direction does a filter flow in a star schema?
From the dimension to the fact.
???
