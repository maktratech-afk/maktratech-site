---
title: Calculation groups
tag: Power BI
date: 2026-12-07
summary: One set of time formulas reused by every measure.
---

## Before you start

- You can write simple measures and know a date table (see "Date tables and dimensions").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

You have 20 measures: Sales, Cost, Profit... For each you want Year to Date, Last Year and Growth. That is 60 extra measures. A **calculation group** lets you write the idea **once** (YTD, Last Year) and apply it to **any** measure. It adds a special column to the report, and the user picks it from a slicer or the matrix.

## Steps: make one

1. In Power BI Desktop open **Model view**.
2. Click **Calculation group** (in the ribbon or by right-clicking). Newer versions have this built in. Older ones need the free tool **Tabular Editor**.
3. Name the group `Time Calc` and its column `Time Calc`.
4. Add the first **calculation item**: name `Current`, expression:

```text
SELECTEDMEASURE ()
```

5. Add item `YTD`:

```text
CALCULATE ( SELECTEDMEASURE (), DATESYTD ( dim_date[Date] ) )
```

6. Add item `Last Year`:

```text
CALCULATE ( SELECTEDMEASURE (), SAMEPERIODLASTYEAR ( dim_date[Date] ) )
```

7. Add item `YoY %`:

```text
VAR cur  = SELECTEDMEASURE ()
VAR prev = CALCULATE ( SELECTEDMEASURE (), SAMEPERIODLASTYEAR ( dim_date[Date] ) )
RETURN DIVIDE ( cur - prev, prev )
```

## Steps: use it

1. Add a **matrix** visual.
2. Put `Time Calc` on **Columns**, `dim_date[Month]` on **Rows**, and a measure like `Total Sales` in **Values**.
3. You see Current, YTD, Last Year and YoY for the same measure. Add `Total Cost` and it works at once.

## Things to know

- The percentage item needs a **format string expression** so the numbers show as %. Set it on the item.
- Implicit measures (dragging a raw column) are turned off when a model has calculation groups. Always use explicit measures.
- Name the items clearly. They show in the report.

## When to use

When you see a copy-paste pattern across many measures. If you have 3 measures only, plain measures are simpler.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Calculation group | One column of reusable calculation items. |
| SELECTEDMEASURE | The measure the user currently has in the visual. |
| Calculation item | One formula inside the group. |

## Check yourself

Try to answer first. Then open the answer.

??? What problem do calculation groups solve?
You write time formulas once and apply them to many measures.
???

??? What does SELECTEDMEASURE() return?
The measure that is being shown in the visual.
???

??? What must you use instead of implicit measures?
Explicit measures written in DAX.
???
