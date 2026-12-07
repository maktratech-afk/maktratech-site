---
title: Slowly changing dimensions in a lakehouse
tag: Interview
date: 2026-12-07
summary: Explain SCD Type 1 and Type 2 and show a MERGE pattern that works with Delta.
---

## The question

> Interview: "How do you handle a customer who changes address, and keep history, in a lakehouse?"

## What the interviewer wants to hear

That you know Type 1 and Type 2, can say which to use, and can describe the steps with Delta MERGE.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"It depends if history matters. **Type 1** overwrites the old value, so no history. **Type 2** keeps history: I close the old row by setting an end date and a current flag to false, and I insert a new row with the new address and a new surrogate key. I use Type 2 when reports must show what was true at the time of the sale. In a lakehouse I do this with a Delta **MERGE**. I compare a **hash of the tracked columns** to find changed rows. The rows for the new version are staged first, then merged in one safe step."

## The columns

`customer_sk` (surrogate key), `customer_id`, `address`, `row_hash`, `valid_from`, `valid_to`, `is_current`

## Steps with code

1. Prepare the incoming rows with a hash:

```python
from pyspark.sql import functions as F
src = (spark.read.table("silver_customers")
        .withColumn("row_hash", F.sha2(F.concat_ws("|", "address", "segment"), 256)))
src.createOrReplaceTempView("src")
```

2. Close the old rows that changed:

```sql
MERGE INTO dim_customer t
USING src s
ON t.customer_id = s.customer_id AND t.is_current = true
WHEN MATCHED AND t.row_hash <> s.row_hash THEN
  UPDATE SET t.is_current = false, t.valid_to = current_date()
```

3. Insert the new versions (new customers and changed ones):

```sql
INSERT INTO dim_customer (customer_id, address, row_hash, valid_from, valid_to, is_current)
SELECT s.customer_id, s.address, s.row_hash,
       current_date() AS valid_from, DATE'9999-12-31' AS valid_to, true AS is_current
FROM src s
LEFT JOIN dim_customer t
  ON t.customer_id = s.customer_id AND t.is_current = true
WHERE t.customer_id IS NULL OR t.row_hash <> s.row_hash
```

(Add a surrogate key in your own way, for example from a row number plus the current maximum key.)

4. In the fact load, join on `customer_id` and the **date range**, or take the key at load time.

## Follow-up questions

??? When is Type 1 enough?
When history does not matter, for example fixing a spelling mistake.
???

??? Why a hash of the tracked columns?
It makes comparing many columns quick and simple.
???

??? What is wrong with a fact table that stores only customer_id?
You lose the history. Facts should point to the surrogate key that was current at the time.
???

## Mistakes to avoid

- Doing Type 2 for every column, so the table grows without a reason.
- Forgetting to close the old row.

See also: [Dimensional modelling for the warehouse](https://maktratech.com/#/post/dimensional-modelling-for-the-warehouse) and [Silver build](https://maktratech.com/#/post/proj-09-silver-build).
