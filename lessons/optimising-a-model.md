---
title: Optimising a model
tag: Power BI
date: 2026-12-07
summary: Make the semantic model smaller and faster with ten simple changes.
---

## Before you start

- A model that works but is large or slow.

## The idea in plain words

Power BI keeps Import data in a very fast memory store. It squeezes columns well, but **more columns and more different values** use more memory and make things slower. Optimising means: keep what you need, and make it small.

## The ten changes, in order

1. **Remove columns you do not use.** The easiest, biggest win. Fewer columns, less memory.
2. **Remove rows you do not need.** Keep only the years people look at.
3. **Use a star schema.** Not one wide table, not a snowflake with many hops.
4. **Choose number types well.** Use whole numbers when you can. Use fixed decimal for money.
5. **Split date and time.** A datetime with seconds has too many unique values. Keep the **date** and a separate **hour** if needed.
6. **Do not load long text** (descriptions, comments) unless you really show it.
7. **Replace text keys with integer keys** for relationships.
8. **Turn off Auto date/time.** It adds hidden tables.
9. **Avoid bi-directional relationships** and many-to-many unless needed.
10. **Hide** fields that are only used for relationships, so users do not drag them by mistake.

## Steps: find what is big

1. Install **DAX Studio** and connect to your model.
2. Open **Advanced**, then **View Metrics** (this is the **VertiPaq Analyzer**).
3. Look at the **Columns** tab. Sort by **Total Size**.
4. The top few columns are your targets. Look at **Cardinality** (number of unique values). High cardinality means big.

## Steps: reduce an expensive column

1. In Power Query, find the column, for example `created_at` with seconds.
2. **Split** it into date and time, or round to the hour.
3. Remove the original column.
4. Close and apply. Compare the model size (File size) before and after.

## Measure the effect

| Check | Before | After |
|---|---|---|
| File size (MB) | | |
| Refresh time | | |
| Slowest visual (ms) | | |

## When Import is still too big

Switch the large fact table to **Direct Lake** (data in Fabric Delta) or use **aggregations**. Do this only after the ten steps above.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Cardinality | The number of different values in a column. |
| VertiPaq | The storage engine of Power BI models. |
| Aggregation table | A small summary table the model uses when it can. |

## Check yourself

Try to answer first. Then open the answer.

??? What is the easiest big win for model size?
Remove columns you do not use.
???

??? Why does a datetime with seconds hurt?
It has very many unique values, so it compresses badly.
???

??? Which tool shows the biggest columns?
VertiPaq Analyzer in DAX Studio.
???
