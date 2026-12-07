---
title: Spark performance and tuning
tag: Fabric
date: 2026-12-07
summary: Why a Spark job is slow, and the simple fixes in the right order.
---

## Before you start

- You can run a notebook and read a table (see "PySpark essentials in Fabric notebooks").

## The idea in plain words

Spark splits your data into pieces, called **partitions**, and works on them at the same time. A job is slow for only a few reasons. Learn the reasons, then fix them in the order below.

## Fix 1: look at the data size first

Before you tune, ask: how many files, how many rows? Thousands of tiny files are the most common cause of slow jobs. Run **OPTIMIZE** (see "Table maintenance").

## Fix 2: read only what you need

```python
df = spark.read.table("orders").select("order_id", "customer_id", "amount")
df = df.filter("order_date >= '2026-01-01'")
```

Choose columns and filter rows **as early as you can**. Do not read everything and filter later.

## Fix 3: be careful with joins

A join is the most costly step because rows move across the network (a **shuffle**). If one table is small, **broadcast** it. Spark then sends the small table to every node and skips the shuffle.

```python
from pyspark.sql.functions import broadcast
result = orders.join(broadcast(dim_customer), "customer_id", "left")
```

## Fix 4: avoid actions that pull everything to one place

| Avoid | Use instead |
|---|---|
| `df.collect()` on big data | `df.limit(10).show()` |
| `df.toPandas()` on big data | Filter first, or stay in Spark |
| A Python loop over rows | A Spark function or a SQL expression |
| A Python UDF for simple things | Built-in functions in `pyspark.sql.functions` |

## Fix 5: watch for skew

If one key has far more rows than others (for example `customer_id = 0`), one task works for ages while the others finish early. Look at the stage page in the Spark UI. Fix by filtering out the junk key, or by splitting the work.

## Fix 6: the right number of partitions

Too few partitions use too little of the cluster. Too many make tiny tasks. You can set the shuffle partition number, but modern Spark has **Adaptive Query Execution** which tunes this by itself. Leave it on.

## Fix 7: try the native engine

Fabric has a **Native Execution Engine** that runs many Spark operations faster using native code. You can turn it on in the **Environment** or the session settings. Test it on your job and compare the run time.

## A simple routine

1. Find the slow step in the **Monitor** page and the Spark UI.
2. Check file sizes and counts.
3. Reduce columns and rows early.
4. Broadcast the small side of joins.
5. Compare run time before and after. Change **one thing at a time**.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Partition | One piece of the data that one task works on. |
| Shuffle | Moving rows between nodes. It is slow. |
| Broadcast join | Send the small table to every node to avoid a shuffle. |
| Skew | Some keys have far more rows than others. |
| AQE | Adaptive Query Execution. Spark tunes the plan while running. |

## Where you use this in the projects

- [Silver build](https://maktratech.com/#/post/proj-09-silver-build) joins and cleans large tables.

## Check yourself

Try to answer first. Then open the answer.

??? What is the most common cause of slow lakehouse jobs?
Too many small files.
???

??? When do you use a broadcast join?
When one of the two tables is small.
???

??? Why avoid collect() on big data?
It pulls all rows to one computer and can crash or take forever.
???
