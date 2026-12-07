---
title: Shaping data with Power Query
tag: Power BI
date: 2026-12-07
summary: Clean data before it enters your model, using clicks you can see and undo.
---

![Power Query cleaning room](img/h-power-query.png)

## Before you start

- Power BI Desktop installed.
- A CSV file with a few messy rows (empty rows, extra spaces, wrong types) works best.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**Power Query** is the cleaning room of Power BI. Every click you make is saved as a **step**. You can see all steps in a list on the right. Refresh runs all steps again, so the cleaning is repeatable.

![Power Query steps](img/b-powerquery.png)

## Steps: open Power Query

1. In Power BI Desktop, click **Get data > Text/CSV**, pick your file.
2. In the preview window, click **Transform Data** (not Load).
3. The **Power Query Editor** opens. On the right you see **Applied Steps**.

## Steps: five clean-ups that you use all the time

| I want to... | Do this |
|---|---|
| Use the first row as column names | Home tab > **Use First Row as Headers** |
| Fix a column type (text, number, date) | Click the small icon next to the column name and choose a type |
| Remove empty rows | Home tab > **Remove Rows > Remove Blank Rows** |
| Trim spaces and fix case | Right-click the column > **Transform > Trim**, then **Capitalize Each Word** |
| Remove a column you do not need | Right-click the column > **Remove** |

Watch the **Applied Steps** list grow by one line after each action.

## Undo a mistake

Click the **X** next to the step you do not want. Or click an earlier step to see how the data looked at that point.

## Save the work

Click **Close & Apply** at the top left. The clean table loads into your model.

## Why not clean in the report?

If you clean in Power Query, the work is saved and repeated at every refresh. If you fix things by hand, you must repeat it every time.

> Tip: In the bank project, most cleaning is done earlier, in Silver. Use Power Query only for small final touches.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Applied Steps | The list of everything you did to the data. |
| Transform | Change the data: trim, split, change type. |
| Close & Apply | Save the steps and load the table. |
| M | The small language behind Power Query. You do not need to write it at first. |

## Check yourself

Try to answer first. Then open the answer.

??? Where can you see everything you did to a table?
In the Applied Steps list in Power Query.
???

??? Why clean in Power Query and not by hand?
The steps are saved and run again on every refresh.
???

??? What does Close & Apply do?
It saves your steps and loads the clean table into the model.
???
