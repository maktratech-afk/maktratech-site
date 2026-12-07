---
title: Measures vs calculated columns
tag: Power BI
date: 2026-12-07
summary: The difference in simple words, with DAX examples you can copy.
---

## Before you start

- A model with a fact table and a dimension.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**DAX** is the formula language of Power BI. You use it in two places.

![Measure or calculated column](img/b-measures.png)

- A **calculated column** adds a new column to a table. It works out an answer for **every row** when the data refreshes, and stores it.
- A **measure** is a number worked out **when the report is shown**, for whatever filters are on screen. It stores nothing.

## A simple rule

If the answer is a number you **add up, average or count**, make a **measure**. If you need a **new label or group** to put on an axis, make a **calculated column**.

## Steps: make a measure

1. In **Report view** click the fact table in the **Data** panel.
2. On the **Home** tab click **New measure**.
3. In the formula bar type:

```text
Total Sales = SUM(fact_sales[amount])
```

4. Press Enter. A small calculator icon appears next to `Total Sales`.
5. Drag `Total Sales` into a card or a chart.

## More measures to copy

```text
Sales Count = COUNTROWS(fact_sales)

Average Sale = DIVIDE([Total Sales], [Sales Count])

Singapore Sales = CALCULATE([Total Sales], dim_customer[city] = "Singapore")
```

`DIVIDE` is safer than `/` because it does not fail when you divide by zero. `CALCULATE` changes the filter and then works out the answer.

## Steps: make a calculated column

1. Click the table `dim_customer`.
2. Click **New column**.
3. Type:

```text
City Group = IF(dim_customer[city] = "Singapore", "Local", "Overseas")
```

Now you can use `City Group` as an axis or a slicer.

## Good habits

- Put measures in the fact table, or in a table called `_Measures`.
- Give measures clear names with spaces, like `Total Sales`.
- Never drag a raw number column into a chart if you need a total. Use a measure.

## Words you will hear

| Word | Simple meaning |
|---|---|
| DAX | The formula language of Power BI. |
| Measure | A calculation that changes with the filters. |
| Calculated column | A new column worked out for each row. |
| CALCULATE | A DAX function that changes the filter first. |

## Where you use this in the projects

- [Power BI build](https://maktratech.com/#/post/proj-12-powerbi-build) has measures for the bank report.

## Check yourself

Try to answer first. Then open the answer.

??? Which one stores nothing?
A measure.
???

??? When do you use a calculated column?
When you need a new label or group to use on an axis or slicer.
???

??? Why use DIVIDE and not the / sign?
DIVIDE handles divide-by-zero without an error.
???
