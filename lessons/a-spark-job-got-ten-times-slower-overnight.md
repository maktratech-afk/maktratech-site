---
title: A Spark job got ten times slower overnight
tag: Interview
date: 2026-12-07
summary: Find what changed first, then check data, files, skew and capacity.
---

## The question

> Interview: "A notebook that ran in 10 minutes yesterday took 100 minutes today. Same code. What do you do?"

## What the interviewer wants to hear

That you ask "what changed?" before touching the code, and know the usual causes: more data, small files, skew, a different pool, or capacity pressure.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"Same code, different speed, so something around it changed. I compare today's run with yesterday's in the **Monitor page and the Spark UI**. I look at **which stage** got slower. Then I check the usual suspects. **Data volume:** did the input get much bigger? **Files:** did a table end up with thousands of small files? **Skew:** is one key now very large, so one task runs for ages? **Environment:** did the runtime, a library version or the pool change? **Capacity:** was the capacity throttled so the job waited? I fix the cause I find, for example run OPTIMIZE, filter the junk key, or reschedule away from the busy time."

## Steps

1. **Compare runs** in Monitor: duration, input size, rows.
2. Open the **Spark UI** of the slow run. Find the longest stage.
3. Look at the **tasks** in that stage. One very long task means skew. Many tiny tasks mean small files.
4. Check the **input table**: file count and size. Run `DESCRIBE DETAIL table_name`.
5. Check **changes**: runtime version, environment libraries, code changes in Git.
6. Check **capacity** at that time in the Capacity Metrics app.
7. Fix and **measure again**. Change one thing at a time.

## Common causes and fixes

| Cause | Sign | Fix |
|---|---|---|
| Many small files | Thousands of tiny tasks | OPTIMIZE, fix the write |
| Data skew | One task takes most of the time | Remove junk keys, salting, broadcast |
| Bigger input | More rows in the first stage | Filter early, partition, incremental |
| New library or runtime | Slowdown after a change | Pin versions, roll back |
| Capacity throttled | Job waited, started late | Reschedule, tune other jobs |

## Follow-up questions

??? How do you see skew?
In the Spark UI stage page, one task has a much longer duration and far more data than the others.
???

??? Where do you check file count of a Delta table?
Run `DESCRIBE DETAIL table_name`. It shows `numFiles` and size.
???

## Mistakes to avoid

- Changing five things at once, so you never learn what helped.
- Blaming Spark and not looking at the data.

See also: [Spark performance and tuning](https://maktratech.com/#/post/spark-performance-and-tuning) and [Table maintenance](https://maktratech.com/#/post/table-maintenance-optimize-vacuum-and-v-order).
