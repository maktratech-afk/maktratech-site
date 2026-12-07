---
title: CALCULATE explained
tag: Power BI
date: 2026-12-07
summary: The most important DAX function: change the filters, then work out the answer.
---

## Before you start

- Read "Row context and filter context".

## The idea in plain words

`CALCULATE` does two things in order:

1. It **changes the filter context** the way you tell it.
2. Then it works out the measure with the new filters.

```text
CALCULATE ( <measure or expression>, <filter 1>, <filter 2>, ... )
```

## Example 1: a fixed filter

```text
Singapore Sales =
CALCULATE ( [Total Sales], dim_customer[country] = "Singapore" )
```

Even if the slicer says India, this measure shows Singapore. The filter you write **replaces** the filter on the same column.

## Example 2: add a second filter

```text
Big Singapore Sales =
CALCULATE ( [Total Sales], dim_customer[country] = "Singapore", fact_sales[amount] > 200 )
```

Filters in the list work together with AND.

## Example 3: remove a filter, to get a share

```text
All Sales = CALCULATE ( [Total Sales], ALL ( dim_customer ) )

Share of Total = DIVIDE ( [Total Sales], [All Sales] )
```

`ALL(table)` clears the filters on that table. Now each country row can show its **percentage of the whole**.

## Example 4: keep other filters but clear one column

```text
Sales All Countries = CALCULATE ( [Total Sales], REMOVEFILTERS ( dim_customer[country] ) )
```

## Example 5: FILTER for harder tests

```text
Sales of Big Orders =
CALCULATE ( [Total Sales], FILTER ( fact_sales, fact_sales[amount] > 200 ) )
```

Use a simple `column = value` when you can. Use `FILTER` when the test needs more than one column or a measure.

## Steps to practise

1. Build a matrix with `dim_customer[country]` in rows and `[Total Sales]`.
2. Add `[Singapore Sales]`. It shows the same number in every row.
3. Add `[All Sales]` and `[Share of Total]`. Format as %.
4. Click a slicer. See which measures react and which do not.

## Common mistakes

- Filtering a **fact** column when you should filter a **dimension** column.
- Forgetting that `ALL` removes the slicer too.
- Using `CALCULATE` where a plain `SUM` is enough.

## Words you will hear

| Word | Simple meaning |
|---|---|
| CALCULATE | Changes the filters, then works out the answer. |
| ALL | Removes filters from a table or columns. |
| REMOVEFILTERS | Same idea as ALL, clearer in CALCULATE. |
| FILTER | Returns the rows that pass a test. |

## Where you use this in the projects

- [Power BI build](https://maktratech.com/#/post/proj-12-powerbi-build) uses CALCULATE for the bank KPIs.

## Check yourself

Try to answer first. Then open the answer.

??? What does CALCULATE do first?
It changes the filter context.
???

??? How do you get a percentage of total?
Divide the measure by CALCULATE([measure], ALL(table)).
???

??? When do you use FILTER inside CALCULATE?
When the test needs several columns or a measure.
???
