---
title: Time intelligence
tag: Power BI
date: 2026-12-07
summary: Year to date, last year, growth and moving averages, with copy-and-paste DAX.
---

## Before you start

- A proper date table, marked as a date table (see "Date tables and dimensions").
- The date table is linked to your fact table.

## The idea in plain words

Time intelligence means comparing a period with another period: this month vs last month, this year so far vs last year so far. DAX has helper functions that move the filter on the date table.

Starter measure:

```text
Total Sales = SUM ( fact_sales[amount] )
```

## Year, quarter and month to date

```text
Sales YTD = TOTALYTD ( [Total Sales], dim_date[Date] )
Sales QTD = TOTALQTD ( [Total Sales], dim_date[Date] )
Sales MTD = TOTALMTD ( [Total Sales], dim_date[Date] )
```

A fiscal year ending 31 March:

```text
Sales FYTD = TOTALYTD ( [Total Sales], dim_date[Date], "3/31" )
```

## Same period last year

```text
Sales LY = CALCULATE ( [Total Sales], SAMEPERIODLASTYEAR ( dim_date[Date] ) )
```

## Move by any amount

```text
Sales Last Month = CALCULATE ( [Total Sales], DATEADD ( dim_date[Date], -1, MONTH ) )
Sales Next Year  = CALCULATE ( [Total Sales], DATEADD ( dim_date[Date], 1, YEAR ) )
```

## Growth

```text
Sales YoY % = DIVIDE ( [Total Sales] - [Sales LY], [Sales LY] )
```

## Rolling 3 months

```text
Sales Rolling 3M =
CALCULATE (
    [Total Sales],
    DATESINPERIOD ( dim_date[Date], MAX ( dim_date[Date] ), -3, MONTH )
)
```

## Steps: test them

1. Add a **matrix**: `dim_date[Year]` and `dim_date[Month]` in rows.
2. Add `[Total Sales]`, `[Sales YTD]`, `[Sales LY]`, `[Sales YoY %]`.
3. Check one month by hand against your data.

## Things that go wrong

| Problem | Cause |
|---|---|
| YTD is the same as the month | The date is not from the date table. Use `dim_date[Date]` in the visual |
| Last year is blank | Gaps in the date table, or the table is not marked as a date table |
| Future months show a flat YTD | Add a test: `IF ( MAX ( dim_date[Date] ) <= TODAY (), ... )` |

## Words you will hear

| Word | Simple meaning |
|---|---|
| YTD | Year to date: from 1 January up to now. |
| SAMEPERIODLASTYEAR | Moves the dates back one year. |
| DATEADD | Moves dates by a number of days, months or years. |

## Check yourself

Try to answer first. Then open the answer.

??? What do you need before time intelligence works?
A complete date table, marked as a date table and linked to the facts.
???

??? Which function gives the same period last year?
SAMEPERIODLASTYEAR.
???

??? How do you get year over year growth?
DIVIDE(this year - last year, last year).
???
