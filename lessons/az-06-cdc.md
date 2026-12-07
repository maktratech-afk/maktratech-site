---
title: Incremental load with a watermark
tag: Project
date: 2026-12-07
summary: Load only changed claims using an updated_at column, a watermark table and a run log, with a three-run test.
---

## What you will build

A pipeline that loads only the claims that **changed** since the last run, instead of copying the whole table every night. This is the incremental load pattern, driven by a **watermark**: a stored timestamp meaning "I have loaded everything up to here".

## Prerequisites

- Lesson 5 done: the `LS_LocalPostgres` linked service works through the self-hosted runtime
- Lesson 4 done: the `claims` table exists in `insurance_oltp`
- You can run SQL in pgAdmin or DBeaver against `insurance_oltp`

## The idea in plain words

1. A small table stores the last watermark, for example `2026-09-27 00:00`.
2. Each run reads only rows where `updated_at` is greater than the watermark.
3. After a successful copy, the watermark moves forward to the largest `updated_at` that was loaded.
4. A run log records what happened, so you can audit and repair.

## Step 1: Add a change-tracking column

The table needs a column that changes whenever a row changes. Add `updated_at` and a trigger that keeps it current.

```sql
ALTER TABLE claims ADD COLUMN updated_at TIMESTAMP DEFAULT NOW();

UPDATE claims SET updated_at = claim_date::timestamp;

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_claims_updated_at
BEFORE UPDATE ON claims
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
```

> Note: Without a trigger, an edited claim would keep its old date and the incremental load would never see the change.

## Step 2: Create the watermark and run-log tables

```sql
CREATE TABLE watermark_table (
  table_name      VARCHAR(50) PRIMARY KEY,
  watermark_value TIMESTAMP
);

INSERT INTO watermark_table VALUES ('claims', '1900-01-01');

CREATE TABLE pipeline_run_log (
  log_id        SERIAL PRIMARY KEY,
  pipeline_name VARCHAR(100),
  run_id        VARCHAR(100),
  table_name    VARCHAR(50),
  old_watermark TIMESTAMP,
  new_watermark TIMESTAMP,
  rows_copied   INT,
  status        VARCHAR(20),
  logged_at     TIMESTAMP DEFAULT NOW()
);
```

The first watermark is the year 1900, so the first run loads everything.

## Step 3: The pipeline PL_Claims_Incremental

The pipeline has two Lookup activities that read the old and the new watermark, a Copy activity that moves only the changed rows, and an If Condition that decides whether anything needs to be recorded. Create a Lookup activity named `LKP_OldWatermark` on the `ControlTable` dataset (a PostgreSQL dataset), keep **First row only** ticked, choose **Query**:

```sql
SELECT watermark_value FROM watermark_table;
```

![LKP_OldWatermark reads the stored watermark](img/xcdc_steps_an-1.png)

Add a second Lookup `LKP_NewWatermark`, linked after the first, with this query. It finds the newest change that exists right now:

```sql
SELECT max(updated_at) AS new_watermark FROM public.claims;
```

![LKP_NewWatermark reads the newest updated_at in the source](img/xcdc_steps_an-2.png)

Add a Copy data activity `CP_Claims_Incremental`. In **Source**, use the PostgreSQL source dataset with `tableName = claims`, choose **Query**, and open the expression builder. The query copies rows changed after the old watermark and up to the new one:

```text
SELECT * FROM public.claims
WHERE updated_at > '@{activity('LKP_OldWatermark').output.firstRow.watermark_value}'
  AND updated_at <= '@{activity('LKP_NewWatermark').output.firstRow.new_watermark}'
```

> Tip: The upper bound `<= new_watermark` matters. A claim saved while the copy is running must not be skipped, because the next run starts exactly at the new watermark.

![The Copy activity source query built from the two lookups](img/xcdc_steps_an-3.png)

In **Sink**, set the dataset parameter `tableName` to an expression so each run writes to its own folder:

```text
@concat('claims_incremental/load_', formatDateTime(utcNow(), 'yyyyMMddHHmmss'))
```

![The sink folder is named with the run time](img/xcdc_steps_an-4.png)

## Step 4: Only move the watermark when something changed

Wrap the work in an **If Condition** named `IF_HasChanges` with this expression, which is true when the source has newer data:

```text
@greater(ticks(activity('LKP_NewWatermark').output.firstRow.new_watermark), ticks(activity('LKP_OldWatermark').output.firstRow.watermark_value))
```

Inside **True**, the order is: Copy, then `LKP_UpdateWatermark`, then `LKP_LogRun`. These two are Lookup activities that run a statement ending in `RETURNING`. A Lookup needs a result set, so `RETURNING` makes an UPDATE or INSERT work inside it.

```text
UPDATE watermark_table
SET watermark_value = '@{activity('LKP_NewWatermark').output.firstRow.new_watermark}'
WHERE table_name = 'claims'
RETURNING watermark_value
```

![LKP_UpdateWatermark moves the watermark after the copy](img/xcdc_steps_an-5.png)

```text
INSERT INTO pipeline_run_log (pipeline_name, run_id, table_name, old_watermark, new_watermark, rows_copied, status)
VALUES ('@{pipeline().Pipeline}', '@{pipeline().RunId}', 'claims',
        '@{activity('LKP_OldWatermark').output.firstRow.watermark_value}',
        '@{activity('LKP_NewWatermark').output.firstRow.new_watermark}',
        @{activity('CP_Claims_Incremental').output.rowsCopied}, 'SUCCESS')
RETURNING log_id
```

![LKP_LogRun writes the run log with the rows copied](img/xcdc_steps_an-6.png)

![The If Condition and its True branch on the canvas](img/xcdc_steps_an-7.png)

In **False**, add `LKP_LogNoChange`. It writes the same log row with `0` rows and the status `NO_CHANGES`, so an empty night is still recorded.

![The False branch logs NO_CHANGES](img/xcdc_steps_an-8.png)

## Step 5: Test it three times

1. Run once. It should copy every claim, and `watermark_table` moves forward.
2. Run again with no changes. It should copy **zero** rows.
3. In the portal add or edit one claim and run again. It should copy exactly that one row.

```sql
SELECT * FROM pipeline_run_log ORDER BY log_id DESC;
```

Testing the empty run and the one-row run is what proves the watermark logic works.

## Check yourself

Try to answer each question before you open it.

??? What is a watermark and where do you store it?
A watermark is the high-water mark of what has been loaded, usually the largest modified timestamp or id. Store it in a small table that the pipeline reads at the start and updates only after a successful copy.
???

??? What breaks an incremental load that uses updated_at?
Rows that change without updating the timestamp, deletes, and clocks that disagree between systems. Deletes need a soft-delete flag or a change feed, and a missing trigger leaves edits invisible.
???

??? Why do you move the watermark after the copy and not before?
If the copy fails after the watermark moved, those rows would be skipped forever. Moving it last means a failed run is simply retried from the old value.
???
