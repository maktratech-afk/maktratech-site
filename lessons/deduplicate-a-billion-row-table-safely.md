---
title: Deduplicate a billion-row table safely
tag: Interview
date: 2026-12-07
summary: Remove duplicates without losing data, with a safe plan and Spark code.
---

## The question

> Interview: "A one-billion-row Delta table has duplicates. How do you remove them safely?"

## What the interviewer wants to hear

Safety first: you test, keep a way back, and use the right rule for "which row wins".

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"First I **decide the rule**: what makes a row a duplicate, and which copy wins. Usually it is the same business key, and the latest update wins. I **never delete in place first**. I build a **new table** with a window function: `row_number()` over the key, ordered by the latest timestamp, and keep row number 1. I **validate**: row count equals distinct key count, no key lost, and sums match on a sample. Then I **swap** the table, for example by overwriting or by MERGE, and keep the old version through **Delta time travel**, so I can go back. For a billion rows I work **by partition** so it is quick and safe."

## Steps with code

1. Find how many duplicates:

```sql
SELECT customer_id, COUNT(*) AS n
FROM big_table
GROUP BY customer_id
HAVING COUNT(*) > 1
```

2. Build the clean data:

```python
from pyspark.sql import functions as F, Window

w = Window.partitionBy("customer_id").orderBy(F.col("updated_at").desc())
clean = (spark.read.table("big_table")
           .withColumn("rn", F.row_number().over(w))
           .filter("rn = 1")
           .drop("rn"))
```

3. Write to a **new table** first:

```python
clean.write.format("delta").mode("overwrite").saveAsTable("big_table_clean")
```

4. **Validate:**

```sql
SELECT COUNT(*) AS rows_, COUNT(DISTINCT customer_id) AS keys_ FROM big_table_clean
```

The two numbers must be equal.

5. Swap, then check again. Keep the old version for a few days. You can read an old version with `VERSION AS OF`.

6. **Stop it coming back:** fix the source of duplicates, or use MERGE on the key in the load.

## Follow-up questions

??? Why not just DELETE the duplicates?
A mistake in a delete on a huge table is costly. A new table, validation and a way back are safer.
???

??? What if two duplicate rows have the same timestamp?
Add a second sort column to break the tie, for example a load ID, so the result is the same every run.
???

??? How do you handle the size?
Work by partition (for example by date or by a hash of the key), and run OPTIMIZE after the write.
???

## Mistakes to avoid

- Using dropDuplicates() without a rule for which row to keep.
- No validation, no way back.

See also: [Silver design](https://maktratech.com/#/post/proj-08-silver-design), where the bank project explains its two de-duplication rules.
