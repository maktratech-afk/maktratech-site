---
title: Delta, Iceberg or Hudi
tag: Fabric
date: 2026-12-07
summary: Three open table formats. What they are and which one Fabric uses.
---

## Before you start

- You know what a Delta table is (see "Delta tables in a lakehouse").

## The idea in plain words

Plain Parquet files are just files. They cannot update one row or keep a history. **Table formats** add a small layer on top of the files. This layer keeps notes about the files, so a folder of Parquet acts like a real table.

There are three popular ones:

| Format | Started by | Short story |
|---|---|---|
| **Delta Lake** | Databricks | The default in Fabric and Databricks |
| **Apache Iceberg** | Netflix | Popular with Snowflake, AWS and many engines |
| **Apache Hudi** | Uber | Strong for fast updates on streaming data |

All three give you the same big gifts: change single rows, safe parallel writes, and time travel.

## What Fabric does

- Fabric stores tables in **Delta**. Every Fabric engine (Spark, SQL, Power BI) understands it.
- OneLake can also let tools that expect **Iceberg** read your Delta tables, and the other way round, through a feature called **metadata virtualization**. The data files are not copied. Only the small "notes" layer is translated.
- Hudi is not a native Fabric format.

> Note: this feature is new and changes often. Check the Microsoft Learn page "OneLake table format virtualization" for the current status before you promise something to a client.

## How to choose

1. Working only in Fabric or Databricks? **Use Delta.** Nothing to decide.
2. Other engines such as Snowflake or Trino must read the same table? **Check Iceberg support**, or share through a shortcut.
3. Already have Hudi tables from another platform? **Read them with Spark**, or convert them to Delta once.

## Interview line

"All three are open table formats on Parquet. Fabric is Delta first, so I keep one copy in OneLake and let other tools read it through shortcuts or format virtualization."

## Words you will hear

| Word | Simple meaning |
|---|---|
| Parquet | A column-based file format that is small and fast. |
| Table format | A layer of notes that makes files act like a table. |
| Time travel | Reading an older version of a table. |
| Metadata | Information about the data, not the data itself. |

## Where you use this in the projects

- [Silver build](https://maktratech.com/#/post/proj-09-silver-build) writes Delta tables.

## Check yourself

Try to answer first. Then open the answer.

??? Which table format is native in Fabric?
Delta.
???

??? What do all three formats add on top of Parquet?
Row-level changes, safe parallel writes and time travel.
???

??? Does format virtualization copy the data?
No. It only translates the small metadata layer.
???
