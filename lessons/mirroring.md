---
title: Mirroring
tag: Fabric
date: 2026-12-07
summary: Keep a live copy of an outside database inside OneLake, with no pipeline to build.
---

## Before you start

- A Fabric workspace on a capacity.
- A source database that mirroring supports, such as Azure SQL Database, Azure Cosmos DB or Snowflake. The list grows, so check the current one.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Normally you build a pipeline to copy data out of a database every night. **Mirroring** does this for you. You point Fabric at the database. Fabric makes a **mirrored database** and keeps it up to date as the source changes. The copy sits in OneLake as Delta tables.

![Mirroring](img/b-mirroring.png)

## Why people like it

- **No pipeline code.** Fewer things to break.
- **Near real time.** Changes arrive within seconds or minutes, not the next day.
- **Reports do not slow the source.** People query the copy, not the live system.
- **Everything works on it.** SQL, Spark, Power BI and shortcuts can all read the mirrored tables.
- Microsoft says the replication compute is free and storage is included up to a limit based on your capacity size. Check the current pricing page, because rules can change.

## Steps: mirror a database (the usual shape)

1. In your workspace click **+ New item**.
2. Search **Mirrored** and pick the type that matches your source, for example **Mirrored Azure SQL Database**.
3. Choose or create the **connection** (server name and login).
4. Choose all tables, or pick the tables you want.
5. Click **Mirror database**.
6. Wait for the status to change to **Running** and rows to show a count.
7. Open the **SQL analytics endpoint** of the mirrored database and run `SELECT TOP 10 * FROM your_table;`

## Mirroring or a pipeline?

| | Mirroring | Pipeline / Copy |
|---|---|---|
| Setup | A few clicks | You design it |
| Latency | Very low | As often as you schedule |
| Change data on the way | No, it is a plain copy | Yes, you can shape it |
| Sources | A fixed list | Hundreds of sources |

Use mirroring to **land** data fast. Then use a notebook or SQL to build Silver and Gold from it.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Mirrored database | The read-only copy of your source inside Fabric. |
| Replication | Copying changes from one system to another. |
| Open mirroring | A way to push data from your own tool into a mirrored database. |

## Where you use this in the projects

- The bank project loads core banking with a pipeline: [Bronze core banking](https://maktratech.com/#/post/proj-05-bronze-core-banking). Mirroring is the newer, simpler option for supported sources.

## Check yourself

Try to answer first. Then open the answer.

??? What does mirroring give you?
A near real time copy of an outside database, kept as Delta tables in OneLake.
???

??? Can you change the data while mirroring?
No. It is a plain copy. Shape it afterwards with SQL or a notebook.
???

??? Why does mirroring protect the source system?
Reports read the copy in Fabric, not the live database.
???
