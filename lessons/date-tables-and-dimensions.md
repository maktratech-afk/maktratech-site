---
title: Date tables and dimensions
tag: Power BI
date: 2026-12-07
summary: Make one good date table. Without it, time intelligence will not work.
---

## Before you start

- A fact table with a date column.

## The idea in plain words

Every model needs **one date table** with one row per day, for the whole range of your data, with no gaps. All fact tables link to it. Then "last year", "this month" and "year to date" work properly.

## Steps: make a date table with DAX

1. In Power BI Desktop click **Modeling**, then **New table**.
2. Type:

```text
dim_date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2020, 1, 1 ), DATE ( 2030, 12, 31 ) ),
    "Year",        YEAR ( [Date] ),
    "Month No",    MONTH ( [Date] ),
    "Month",       FORMAT ( [Date], "MMM" ),
    "Quarter",     "Q" & QUARTER ( [Date] ),
    "Year Month",  FORMAT ( [Date], "YYYY-MM" ),
    "Weekday",     FORMAT ( [Date], "ddd" ),
    "Is Weekend",  WEEKDAY ( [Date], 2 ) > 5
)
```

3. Press Enter. The table appears.

(You can use `CALENDARAUTO()` to find the range from your data. But a fixed range is easier to control.)

## Steps: tell Power BI it is a date table

1. Right-click the table, choose **Mark as date table**.
2. Choose the **Date** column. Click **OK**.

## Steps: sort the month name

1. Click the **Month** column.
2. In **Column tools**, choose **Sort by column**, then **Month No**.

Now months show Jan, Feb, Mar and not Apr, Aug, Dec.

## Steps: link it

1. Go to **Model view**.
2. Drag `fact_sales[order_date]` to `dim_date[Date]`.
3. Check: one-to-many, single direction.

## Switch off the automatic one

Power BI can make hidden date tables for every date column. They waste memory. Turn them off: **File, Options, Current file, Data load, Time intelligence, untick "Auto date/time"**.

## A date table in SQL (for Gold)

In the warehouse make `dim_date` with a `date_key` like `20261207`, plus year, month, quarter, week and holiday flags. Use it for all reports, so every report uses the same calendar. Add fiscal year if your company uses one.

## Good habits

- One date table. Many facts link to it.
- Use **role-playing**: if a fact has order date and ship date, link one as active and the other as inactive and use `USERELATIONSHIP` in a measure.
- Keep the date column a real **Date** type with no time part.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Date table | A table with one row per day and no gaps. |
| Mark as date table | Tell Power BI which table to use for time functions. |
| Role-playing dimension | One dimension used for more than one date, like order and ship date. |

## Where you use this in the projects

- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) includes a date dimension.

## Check yourself

Try to answer first. Then open the answer.

??? Why must a date table have no gaps?
Time intelligence functions need every day to be present.
???

??? How do you make month names sort Jan to Dec?
Sort the Month column by Month No.
???

??? Why switch off Auto date/time?
It makes hidden date tables that waste memory.
???
