---
title: Performance Analyzer and DAX Studio
tag: Power BI
date: 2026-12-07
summary: Find the slow visual and the slow measure, with two free tools.
---

## Before you start

- A report that feels slow.

## The idea in plain words

Do not guess why a report is slow. **Measure** it. Two tools help. **Performance Analyzer** is inside Power BI Desktop and tells you **which visual** is slow. **DAX Studio** is a free tool that lets you look at the **DAX query** behind the visual.

## Steps: Performance Analyzer

1. In Power BI Desktop, click **View**, then **Performance analyzer**.
2. Click **Start recording**.
3. Click **Refresh visuals** (or click through your report).
4. Each visual shows a time split in three parts:
   - **DAX query**: the time the engine needed to work out the numbers,
   - **Visual display**: the time to draw the chart,
   - **Other**: waiting for other things.
5. Sort by the biggest. Click **Copy query** on the slowest visual.

What to look for:

| If the time is mostly in | Then |
|---|---|
| DAX query | Fix the measure or the model |
| Visual display | Use fewer points or fewer visuals on the page |
| Other | Too many visuals at once. Reduce them |

## Steps: DAX Studio

1. Download **DAX Studio** (free) and install it.
2. Open your report in Power BI Desktop, then open DAX Studio and **connect** to it.
3. Paste the query you copied.
4. Click **All Queries** under **Traces** and **Server Timings** and run the query.
5. Look at the **Storage Engine** and **Formula Engine** time:
   - Mostly **Storage Engine** and fast = fine.
   - Mostly **Formula Engine** = your DAX does heavy row by row work. Rewrite it with simpler functions.
6. Check the **number of storage engine queries**. Many small queries often mean slow DAX.

## Quick wins

1. Reduce the number of visuals on a page. Ten is enough.
2. Replace a big table visual with a smaller summary.
3. Use measures with simple functions (`SUM`) instead of complex `FILTER` loops.
4. Remove cross-filter and bi-directional relationships that are not needed.
5. Use **variables** so a value is worked out once.

## Habit

Keep a small table with the **time before and after** each change. If you cannot show it got faster, it may not have.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Performance Analyzer | A Desktop tool that times each visual. |
| Storage engine | Reads data from the model. |
| Formula engine | Does the DAX logic. |
| DAX Studio | A free tool to run and time DAX queries. |

## Check yourself

Try to answer first. Then open the answer.

??? What three times does Performance Analyzer show?
DAX query, Visual display and Other.
???

??? What does a high Formula Engine time suggest?
The DAX is doing heavy row by row work and should be simplified.
???

??? Why record times before and after a change?
To prove the change helped.
???
