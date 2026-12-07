---
title: Table maintenance: OPTIMIZE, VACUUM and V-Order
tag: Fabric
date: 2026-12-07
summary: Keep Delta tables fast and clean with three simple tools.
---

## Before you start

- You made a Delta table (see "Delta tables in a lakehouse").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Every write adds new small files. After weeks you have thousands of tiny files. Reading gets slow. Old files that nobody needs also pile up. Three tools fix this.

| Tool | What it does | Plain picture |
|---|---|---|
| **OPTIMIZE** | Joins many small files into fewer big files | Packing loose papers into folders |
| **VACUUM** | Deletes old files that the table no longer uses | Taking out the rubbish |
| **V-Order** | A special way to write Parquet that makes Power BI and SQL read faster | Sorting the books so you find them quickly |

## Steps: run maintenance with a notebook

1. Open a notebook linked to your lakehouse.
2. Run OPTIMIZE:

```sql
%%sql
OPTIMIZE my_table
```

3. Run OPTIMIZE with V-Order:

```sql
%%sql
OPTIMIZE my_table VORDER
```

4. Run VACUUM (the default keeps 7 days of history):

```sql
%%sql
VACUUM my_table
```

## Steps: run it from the screen, no code

1. In the lakehouse, find the table. Click **...** next to its name.
2. Choose **Maintenance**.
3. Tick **Run OPTIMIZE**, tick **V-Order** if you want it, tick **Run VACUUM**. Pick the retention (7 days is a safe start).
4. Click **Run now**.

## Rules of thumb

- Run it **on a schedule** (for example, once a week), not after every load.
- **Do not VACUUM below 7 days.** A job that is still reading old files, or time travel, can break.
- Small files are the number one reason for a slow lakehouse. Check file counts before you tune anything else.
- V-Order costs a little extra at write time. It helps most for tables read by **Power BI and SQL**. Whether it is on by default depends on your Fabric runtime, so check your setting.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Small file problem | Too many tiny files make reads slow. |
| Retention | How long old files are kept before VACUUM can delete them. |
| V-Order | A write-time layout that speeds up reads in Fabric engines. |

## Where you use this in the projects

- [Silver build](https://maktratech.com/#/post/proj-09-silver-build) writes many tables, so maintenance matters there.

## Check yourself

Try to answer first. Then open the answer.

??? What does OPTIMIZE do?
It joins small files into bigger ones so reads are faster.
???

??? What does VACUUM do?
It deletes old files that the table no longer needs.
???

??? How often should you run maintenance?
On a schedule, like weekly, not after every small load.
???
