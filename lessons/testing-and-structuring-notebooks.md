---
title: Testing and structuring notebooks
tag: Fabric
date: 2026-12-07
summary: Keep notebooks tidy, small and safe to change.
---

## Before you start

- You have written a notebook with a few steps.

## The idea in plain words

A notebook with 300 lines in one cell is hard to read and hard to trust. Good teams keep notebooks **small**, put logic in **functions**, and **test** them. This is not hard. Start with the steps below.

## A simple structure for every notebook

1. **Parameters** (the parameter cell).
2. **Imports and settings.**
3. **Functions** (each does one job).
4. **Main steps:** read, transform, write.
5. **Checks:** row counts, nulls, duplicates.
6. **Exit** with a short result message.

## Put one job in one function

```python
from pyspark.sql import functions as F

def clean_customers(df):
    return (df
        .withColumn("name", F.initcap(F.trim("name")))
        .dropDuplicates(["customer_id"]))
```

A function like this is easy to test, because it takes a DataFrame in and gives a DataFrame out.

## Test with a tiny table

```python
test_in = spark.createDataFrame([(1, "  anil "), (1, "anil")], ["customer_id", "name"])
out = clean_customers(test_in)
assert out.count() == 1
assert out.first()["name"] == "Anil"
print("test passed")
```

`assert` stops the notebook with an error if the check is false. Put such tests in a separate **test notebook** and run it before you release.

## Add data checks at the end

```python
n = result.count()
assert n > 0, "No rows were written"
dups = n - result.dropDuplicates(["customer_id"]).count()
assert dups == 0, f"{dups} duplicate customers"
```

If a check fails, the pipeline fails and you know at once. This is better than finding bad numbers in a report a week later.

## Share code between notebooks

- Put shared functions in a notebook called `nb_common` and call it with `%run nb_common` at the top of others.
- For bigger teams, put code in a Python package and install it in an **Environment**.

## Habits that save you

- Keep **config** (table names, paths) in the parameter cell, not scattered in the code.
- Name notebooks with a prefix: `nb_bronze_`, `nb_silver_`, `nb_gold_`.
- Use **Git integration** so changes are saved and reviewed (see "Git integration for Fabric items").
- Do not leave `display()` and `show()` of huge tables in production code.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Function | A named block of code that does one job. |
| assert | A line that fails if a condition is false. |
| %run | Runs another notebook inside this one. |
| Unit test | A small test of one function. |

## Where you use this in the projects

- [Silver build](https://maktratech.com/#/post/proj-09-silver-build) uses checks and data quality flags.

## Check yourself

Try to answer first. Then open the answer.

??? Why put logic in functions?
They are easy to read, reuse and test.
???

??? What does assert do?
It stops the notebook with an error when the check is false.
???

??? How can notebooks share code?
Use %run with a common notebook, or an installed package in an Environment.
???
