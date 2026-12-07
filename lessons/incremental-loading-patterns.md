---
title: Incremental loading patterns
tag: Fabric
date: 2026-12-07
summary: Load only new and changed rows with a watermark, step by step.
---

## Before you start

- You know how to use Lookup and Copy (see "Pipeline parameters and control flow").
- A source table with a column that changes when a row changes, like `modified_date`, or an ever-growing `id`.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **full load** copies every row every time. That is slow when a table has millions of rows. An **incremental load** copies only what is new or changed since last time. To know where "last time" was, you save a **watermark**, which is the highest value you loaded so far.

![The four steps](img/b-incremental.png)

## Steps: build the watermark pattern

1. Make a small table `watermark_table` with columns `table_name` and `last_value`. Add one row: `orders`, `1900-01-01`.
2. In a pipeline add **Lookup (old)**: `SELECT last_value FROM watermark_table WHERE table_name = 'orders'`
3. Add **Lookup (new)**: `SELECT MAX(modified_date) AS new_value FROM orders` on the source.
4. Add **Copy data**. In the source query type:

```text
SELECT * FROM orders
WHERE modified_date >  '@{activity('Lookup_old').output.firstRow.last_value}'
  AND modified_date <= '@{activity('Lookup_new').output.firstRow.new_value}'
```

5. Add a **Script** or **Stored procedure** activity after the Copy to update the watermark:

```text
UPDATE watermark_table
SET last_value = '@{activity('Lookup_new').output.firstRow.new_value}'
WHERE table_name = 'orders'
```

6. Run it twice. The second run should copy zero or only a few rows.

## Why the "new" value is read first

If rows arrive while you copy, you could miss them. Reading the new maximum first, and copying only up to it, keeps the load safe. The next run starts exactly there.

## Other patterns

| Pattern | Use when |
|---|---|
| Watermark on modified date | The source has a trustworthy modified column |
| Watermark on an ID | Rows are only added, never changed |
| Change Data Capture (CDC) | You must also catch deletes and every change |
| File drop | New files arrive in a folder. Load each file once |
| Mirroring | The source is supported and you want a live copy |

## Safe habits

- Make the load **safe to run twice**: use MERGE or replace the partition, so a re-run does not create duplicates.
- Do a **full reload** now and then, or when something looks wrong.
- Log how many rows each run copied.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Watermark | The last value you loaded. |
| CDC | Change Data Capture. A way to get every insert, update and delete. |
| Idempotent | Safe to run again. The result stays the same. |

## Where you use this in the projects

- [Bronze: core banking](https://maktratech.com/#/post/proj-05-bronze-core-banking) uses a control table and a watermark.
- [CDC lesson](https://maktratech.com/#/post/az-06-cdc) shows the Azure way.

## Check yourself

Try to answer first. Then open the answer.

??? What is a watermark?
The highest value you have loaded so far, saved for the next run.
???

??? Why make a load idempotent?
So a re-run does not create duplicates.
???

??? Which pattern catches deletes?
CDC (Change Data Capture).
???
