---
title: A report is slow: how do you diagnose it?
tag: Interview
date: 2026-12-07
summary: A clear order of checks: visuals, DAX, model, data source, capacity.
---

## The question

> Interview: "Users complain that a Power BI report is slow. How do you find out why?"

## What the interviewer wants to hear

That you measure before you change anything, and that you know the layers: visuals, DAX, model, source, capacity.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I do not guess. I first ask **what is slow**: opening the page, a slicer click, or the refresh. Then I use **Performance Analyzer** in Desktop to time each visual. It splits time into DAX query, visual display and other. If the **DAX query** is slow, I copy the query into **DAX Studio** and look at storage engine and formula engine time, and then fix the measure or the model. If **visual display** is slow, I reduce points and the number of visuals. If it is slow only at certain hours, I check the **capacity** for throttling. I also check the **storage mode**: a DirectQuery model depends on the speed of the source. After each change I measure again."

## Steps

1. Ask: which page, which action, which users, which time?
2. **Performance Analyzer:** start recording, refresh visuals, sort by duration.
3. Copy the slowest query to **DAX Studio**. Check server timings.
4. Check the **model:** unused columns, high cardinality columns, many-to-many, bi-directional filters, no date table, auto date/time on.
5. Check **measures:** nested iterators, repeated work without variables.
6. Check the **source:** DirectQuery? query folding? Direct Lake fallback?
7. Check the **page:** too many visuals, big tables, many slicers.
8. Check **capacity** at the time of the complaint.
9. Change **one thing**, measure, write down before and after.

## Quick fixes that often work

| Problem | Fix |
|---|---|
| 30 visuals on a page | Cut to about 10, use drill-through |
| Big table visual | Summarise, filter by default |
| Wide model | Remove unused columns |
| Slow measure | Use variables and simple functions |
| DirectQuery | Use Import or Direct Lake if possible |
| Capacity pressure | Spread refreshes, tune heavy jobs |

## Follow-up questions

??? What does a high formula engine time mean?
The DAX is doing a lot of row-by-row work. Simplify the measure.
???

??? Why can a model with fewer columns be faster?
Less data in memory, better compression, smaller scans.
???

## Mistakes to avoid

- Changing visuals at random without measuring.
- Not asking who is affected and when.

See also: [Performance Analyzer and DAX Studio](https://maktratech.com/#/post/performance-analyzer-and-dax-studio) and [Optimising a model](https://maktratech.com/#/post/optimising-a-model).
