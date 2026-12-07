---
title: Practical ways to reduce capacity use
tag: Fabric
date: 2026-12-07
summary: Ten checks that save real money, in the order to try them.
---

## Before you start

- Look at the Capacity Metrics app first, so you know where the cost is.

## The idea in plain words

Do not guess. First find the **top five items** by capacity use. Then use the list below on each one.

## The checklist

1. **Pause the capacity when nobody uses it** (a dev or training capacity at night and weekends). A paused pay-as-you-go capacity does not charge for compute.
2. **Right-size the SKU.** If usage stays below half, try a smaller one. If you are throttled, go bigger or tune.
3. **Spread schedules.** Do not run twenty jobs at 00:00. Spread them across the night.
4. **Stop sessions.** Close Spark sessions and notebooks you finished. Use **high concurrency** for many small notebooks.
5. **Fix small files.** Run **OPTIMIZE** on busy tables. Reading many tiny files wastes compute.
6. **Load incrementally.** Do not copy a full 50-million-row table every day. Use a watermark.
7. **Refresh less.** A semantic model that nobody opens does not need an hourly refresh. Use **Direct Lake** to avoid big refreshes.
8. **Filter early in Spark.** Read fewer columns and rows. Broadcast small tables in joins.
9. **Do not build huge reports on huge visuals.** A table visual with 1 million rows is a cost. Limit the data on the page.
10. **Delete what is not used.** Old test items, forgotten dataflows and unused models keep refreshing.

## A simple monthly routine

1. Open the Capacity Metrics app. Write down the top five items.
2. Pick the biggest one. Apply the checklist.
3. Compare next month. Write the saving in a small table.

## What not to do

- Do not buy a larger capacity before you tune. You will just fill it.
- Do not turn off **all** monitoring to "save cost".
- Do not delete things without checking **lineage**.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Right-sizing | Choosing a capacity that fits the real load. |
| Pause | Stop a capacity so it does not charge for compute. |
| Concurrency | Several jobs sharing resources at once. |

## Check yourself

Try to answer first. Then open the answer.

??? What is the first step to reduce capacity use?
Find the top items by use in the Capacity Metrics app.
???

??? Why spread schedules?
Many jobs at the same time create a spike and can cause throttling.
???

??? Why avoid buying a bigger capacity first?
Tuning is cheaper, and the new capacity would just fill up with the same waste.
???
