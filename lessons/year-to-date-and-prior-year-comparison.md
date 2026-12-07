---
title: Year-to-date and prior-year comparison
tag: Interview
date: 2026-12-07
summary: Write the DAX, explain the date table, and talk about the traps.
---

## The question

> Interview: "Write measures for sales year to date, sales last year, and growth. What do you need in the model?"

## What the interviewer wants to hear

That you start from the model (a proper date table), write simple correct DAX, and mention the traps such as incomplete periods.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"First I need a **proper date table**: one row per day, no gaps, marked as a date table and related to the fact. Then the measures are short."

```text
Total Sales = SUM ( fact_sales[amount] )

Sales YTD = TOTALYTD ( [Total Sales], dim_date[Date] )

Sales LY = CALCULATE ( [Total Sales], SAMEPERIODLASTYEAR ( dim_date[Date] ) )

Sales YoY % = DIVIDE ( [Total Sales] - [Sales LY], [Sales LY] )
```

"I use **DIVIDE** so a zero last year does not cause an error. And I test with a matrix of year and month, and check one number by hand."

## Steps to check it

1. Build a matrix with `dim_date[Year]` and `dim_date[Month]`.
2. Add the four measures.
3. Pick one month. Add the data by hand from the source. Compare.
4. Check January: YTD should equal the month. Check December: YTD should equal the year.

## The traps

| Trap | Fix |
|---|---|
| No date table, or gaps | Make a full calendar and mark it as a date table |
| Using the fact's date column in the visual | Use `dim_date[Date]` |
| Current year incomplete, so YoY looks bad | Compare to the same period (YTD vs prior YTD), or stop at the last date with data |
| Fiscal year | `TOTALYTD ( [Total Sales], dim_date[Date], "3/31" )` for a year ending 31 March |
| Many facts, many dates | One date table, role-playing with `USERELATIONSHIP` |

## Prior year to date (a fair comparison)

```text
Sales PYTD =
CALCULATE ( [Sales YTD], SAMEPERIODLASTYEAR ( dim_date[Date] ) )
```

## Follow-up questions

??? Why not a calculated column for year to date?
A measure reacts to the filters on the report. A column is fixed and gives the wrong answer for most views.
???

??? How would you do this for ten measures at once?
Use a calculation group with items for YTD, Last Year and YoY, and apply it to any measure.
???

## Mistakes to avoid

- Forgetting the date table.
- Comparing a full last year to a part of this year.

See also: [Time intelligence](https://maktratech.com/#/post/time-intelligence), [Date tables and dimensions](https://maktratech.com/#/post/date-tables-and-dimensions) and [Calculation groups](https://maktratech.com/#/post/calculation-groups).
