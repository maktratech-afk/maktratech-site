---
title: Delta tables in a lakehouse
tag: Fabric
date: 2026-12-07
summary: What a Delta table is and how to make, read and change one.
---

![Delta table with a diary](img/h-delta-log.png)

## Before you start

- You made a lakehouse (see "Workspaces, items and licensing").
- You have opened a notebook before, or follow the notebook lesson first.

## The idea in plain words

A **Delta table** is a folder of data files plus a small diary. The data files are Parquet. The diary is called the **delta log**. It records every change.

![Inside a Delta table](img/b-delta.png)

Because of the diary you can:

- change or delete single rows, which plain files cannot do,
- go back and see the table as it was yesterday (**time travel**),
- let two jobs write at the same time without breaking the table.

## Steps: make a Delta table with a notebook

1. Open your workspace. Click **+ New item** and choose **Notebook**.
2. On the left, click **Add data items**, then choose your lakehouse. Now the notebook is linked to it.
3. In the first cell paste this and press the **Run** button (the triangle):

```python
data = [(1, "Anil", "Singapore"), (2, "Mei", "Singapore"), (3, "Ravi", "India")]
df = spark.createDataFrame(data, ["customer_id", "name", "country"])
df.write.format("delta").mode("overwrite").saveAsTable("customers_demo")
```

4. Wait until the cell shows a green tick.
5. In the left lakehouse panel, click **Tables** and refresh. You will see `customers_demo`.

## Steps: read it and change it

In a new cell:

```python
spark.sql("SELECT * FROM customers_demo").show()
```

Change one row with SQL:

```python
spark.sql("UPDATE customers_demo SET country = 'UAE' WHERE customer_id = 3")
```

See the history (the diary):

```python
spark.sql("DESCRIBE HISTORY customers_demo").show(truncate=False)
```

You will see a row for the create and a row for the update.

## Keep tables healthy

Over time a table gets many small files. Two commands help:

```python
spark.sql("OPTIMIZE customers_demo")
spark.sql("VACUUM customers_demo")
```

`OPTIMIZE` joins small files into bigger ones. `VACUUM` removes old files that nobody needs. Run them once in a while, not every minute.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Delta log | The diary of changes inside a Delta table. |
| Time travel | Reading an old version of a table. |
| OPTIMIZE | Joins small files for faster reads. |
| VACUUM | Deletes old files no longer needed. |

## Where you use this in the projects

- [Bronze: core banking](https://maktratech.com/#/post/proj-05-bronze-core-banking) writes Delta tables.
- [Silver build](https://maktratech.com/#/post/proj-09-silver-build) updates and merges Delta tables.

## Check yourself

Try to answer first. Then open the answer.

??? What two things make up a Delta table?
Parquet data files and a delta log that records changes.
???

??? How do you see the history of a Delta table?
Run DESCRIBE HISTORY table_name.
???

??? What does OPTIMIZE do?
It joins many small files into fewer bigger ones, so reading is faster.
???
