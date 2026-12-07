---
title: Spark job definitions
tag: Fabric
date: 2026-12-07
summary: Run a Python or Scala file as a Spark job, with no notebook.
---

## Before you start

- A lakehouse.
- Basic Python (a `.py` file).

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A notebook is great for learning. For production, many teams prefer a plain code file, kept in Git, tested, and run as a **job**. In Fabric this item is called a **Spark job definition**.

| | Notebook | Spark job definition |
|---|---|---|
| Format | Cells | A `.py` file (or a Scala/Java `.jar`) |
| Best for | Exploring, learning | Stable production jobs |
| Code review | Harder | Easy (normal code files) |
| Parameters | Parameter cell | Command line arguments |

## Steps: make one

1. Write a file `main.py`:

```python
import sys
from pyspark.sql import SparkSession

spark = SparkSession.builder.getOrCreate()
table = sys.argv[1] if len(sys.argv) > 1 else "orders"

df = spark.read.table(table)
df.groupBy("country").count().write.mode("overwrite").saveAsTable(table + "_by_country")
```

2. In your workspace click **+ New item**, then **Spark Job Definition**. Name it `sjd_orders_summary`.
3. Choose the language **PySpark (Python)**.
4. Under **Main definition file** upload `main.py`.
5. Under **Command line arguments** type: `orders`
6. Under **Lakehouse reference** choose your lakehouse (it becomes the default lakehouse).
7. Click **Run**. Watch it in the **Monitor** page.

## Run it on a schedule or in a pipeline

Use the **Schedule** button on the item, or add a **Spark job definition** activity in a pipeline.

## When to choose it

- Your team already works in an IDE like VS Code with Git and tests.
- You want the same job code across dev, test and prod.
- Your logic is bigger than what is nice to keep in notebook cells.

Otherwise, a clean notebook run from a pipeline is easier, and fine.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Spark job definition | An item that runs a code file as a Spark job. |
| Main definition file | The file where the job starts. |
| Command line argument | A value passed to the file when it starts. |

## Check yourself

Try to answer first. Then open the answer.

??? What is the main difference from a notebook?
A Spark job definition runs a code file (.py or .jar) instead of cells.
???

??? How do you pass a value into the job?
With command line arguments.
???

??? When is a notebook still fine?
For most jobs, when it is kept clean and run from a pipeline.
???
