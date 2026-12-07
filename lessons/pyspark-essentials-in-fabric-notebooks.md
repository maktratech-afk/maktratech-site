---
title: PySpark essentials in Fabric notebooks
tag: Fabric
date: 2026-12-07
summary: Read, filter, join and write data with a notebook. No Python knowledge needed.
---

![Spark spreading work](img/h-spark.png)

## Before you start

- A lakehouse with at least one table (see "Delta tables in a lakehouse").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **notebook** is a page with small blocks of code, called **cells**. You run one cell at a time. **PySpark** is Python that talks to Spark, an engine that handles big data by splitting work across many small computers.

![A notebook is a list of cells](img/b-notebook.png)

You do not need to know how Spark works inside. You write simple lines. Spark does the heavy part.

## Steps: open a notebook

1. In your workspace click **+ New item**, then **Notebook**.
2. In the left panel click **Add data items** and attach your lakehouse.
3. Click inside the first cell. Type code. Press **Shift + Enter** to run it.

The first run takes a minute because Spark has to start. After that it is fast.

## Five lines you will use all the time

**1. Read a table**

```python
df = spark.read.table("customers_demo")
```

**2. Look at the data**

```python
df.show(5)
```

**3. Keep only some rows**

```python
from pyspark.sql import functions as F
sg = df.filter(F.col("country") == "Singapore")
```

**4. Add or change a column**

```python
df2 = df.withColumn("name_upper", F.upper(F.col("name")))
```

**5. Save as a table**

```python
df2.write.format("delta").mode("overwrite").saveAsTable("customers_clean")
```

## Join two tables

```python
orders = spark.read.table("orders")
joined = orders.join(df, on="customer_id", how="left")
```

`left` keeps every order, even when the customer is missing.

## Count rows by group

```python
df.groupBy("country").count().show()
```

## Good habits

- Name cells in comments, like `# Step 1: read bronze`.
- Run from top to bottom. If a cell fails, fix it, then run it again.
- Do not leave a notebook running. Stop the session when you finish.

## Words you will hear

| Word | Simple meaning |
|---|---|
| DataFrame | A table in memory, with rows and columns. |
| Cell | One block of code in a notebook. |
| Session | The Spark computer running your code. |
| Lazy | Spark waits to run until you ask for a result. |

## Where you use this in the projects

- [Silver build](https://maktratech.com/#/post/proj-09-silver-build) uses the same pattern in bigger notebooks.

## Check yourself

Try to answer first. Then open the answer.

??? What is a DataFrame?
A table of rows and columns held in memory by Spark.
???

??? How do you keep only rows where country is Singapore?
df.filter(F.col("country") == "Singapore")
???

??? What does a left join keep?
Every row from the left table, even when there is no match on the right.
???
