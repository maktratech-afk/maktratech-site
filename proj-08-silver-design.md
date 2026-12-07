---
title: Silver 1: what Silver has to fix and the two de-duplication rules
tag: Project
date: 2026-12-07
summary: Check what Bronze gave you, see the real data problems, and learn the latest_snapshot and latest_version rules.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- The Bronze layer loaded as in the Bronze lessons: 20 tables in `lh_bronze`
- The lakehouse `lh_silver` in the workspace `ws-bank-dev`
- The seven notebook files: download [silver_notebooks.zip](https://maktratech.com/project/silver_notebooks.zip) and unzip it
- The query file [Silver_Layer_Queries.sql](https://maktratech.com/project/Silver_Layer_Queries.sql)
- Basic reading of Python. You do not need to write PySpark yourself, because the notebooks are supplied and explained

## Overview

Bronze keeps exactly what each source sent, including its mistakes. Silver turns that into data a report can trust: one row per thing, real dates and numbers instead of text, codes written one way, nested JSON opened out, history preserved where it matters, and bad rows flagged rather than hidden.

Silver is built with notebooks in PySpark, not pipelines. That is the main change from Bronze: the same medallion idea, a different tool. A pipeline moves data; a notebook reshapes it.

![Bronze keeps the raw record. Silver makes it usable.](img/sv-1.png)

Six notebooks build 21 Silver tables, and a seventh counts the data quality flags.

![The six build notebooks and what each one covers](img/sv-2.png)

## Before you start: check what Bronze gave you

Silver can only clean what Bronze captured. If an ingestion setting lost something, no amount of PySpark brings it back, so check these three things first. In the lab build, all three were different from what was expected, and each one changed a Silver result.

1. In the lh_bronze SQL analytics endpoint, check which tables carry the Bronze load columns:

```sql
SELECT TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND COLUMN_NAME = '_ingested_at'
ORDER BY TABLE_NAME;
```

2. Any table missing from that list was loaded without **Additional columns** on its Copy activity. The notebooks cope with this, but the Bronze audit trail is lost for those tables.
3. Check the shape of the two nested sources:

```sql
SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME IN ('crm_complaints', 'fx_rates_raw')
ORDER BY TABLE_NAME, ORDINAL_POSITION;
```

4. A column named notes means the array arrived as JSON text, which is what we want. Columns named notes.note_ts and notes.author mean the Copy flattened the array and kept only the first note of each complaint. The same applies to rates on fx_rates_raw.
5. Check the FX history table exists:

```sql
SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME LIKE 'fx%';
```

The notebooks handle every one of these cases, and print a message when something is missing rather than failing. But the row counts in this lab assume a complete Bronze, so expect smaller numbers where a source was flattened or never loaded.

> Tip: "Every one of these is a Bronze decision that Silver has to live with. When you design ingestion, you are deciding what the next three layers will be able to do."

## Part 1: What Silver has to fix

Before writing any code, look at the actual problems. Every one below is really in the data, and each drives a rule in the notebooks.

**Problem 1: Bronze holds the same row many times.** Bronze is append only. A full table such as branches is copied whole on every run, so after three runs there are three copies of all 50 branches. An incremental table such as customers gets a new row every time a customer changes, so one customer can have five rows. Silver keeps one row per branch and one per customer.

**Problem 2: everything is text.** A Copy activity writes what it read, so amount is the text "2633.92" and txn_ts is the text "2026-11-20 14:05:00". You cannot add up text or compare dates written as text. Silver casts every column to a real type.

**Problem 3: the external sources are messy.** Run these two queries on Bronze and show the output.

```text
-- the credit bureau writes the same band five different ways
SELECT score_band, COUNT(*) AS rows
FROM dbo.bureau_scores GROUP BY score_band ORDER BY rows DESC;
 
-- and the CRM writes the same category five different ways
SELECT category, COUNT(*) AS rows
FROM dbo.crm_complaints GROUP BY category ORDER BY rows DESC;
```

The first returns ten bands where there should be five: Excellent and EXCELLENT are the same thing. The second returns fifteen categories where there should be five: Card, CARD, card, and Digital Banking, digital banking, DIGITAL_BANKING.

Here is the full list of what this lab cleans. Every count comes from the real files.

| Source | Problem | Rows | What Silver does |
|---|---|---|---|
| Bureau | `credit_score holds the text NH for no history` | 2,114 | Keep the number, leave NH as null, flag it |
| Bureau | `credit_score is blank` | 204 | Null and flagged |
| Bureau | `score_band in mixed case` | 852 | One case for all |
| Bureau | `generated_on as 03/04/2026 in two files` | 35,750 | Parse both formats into one date |
| Bureau | Same customer and month twice | 634 | Keep one row |
| Bureau | `customer_ref not in our customers` | 420 | Keep, but it will not join |
| CRM | `category written five ways` | ~1,000 | One spelling for all |
| CRM | Duplicate complaint_id | 28 | Keep one row |
| CRM | `resolved_at earlier than opened_at` | 21 | Keep, flagged |
| CRM | Null customer_ref | 55 | Keep, flagged |
| CRM | `resolution and notes are JSON text` | all | Parse into columns and rows |
| Holidays | The same date listed twice | 1 | Keep one row |
| Core banking | Reversed transactions still in the table | 5,008 | Mark so totals exclude them |

The core banking tables are otherwise clean, which is realistic: a bank controls its own database, but has no control over what a partner sends.

## Part 2: The two rules that remove duplicates

Almost every Silver table starts the same way: pick the right copy of each row. Which rule applies depends on how Bronze loaded it.

| Rule | Used for | How it works |
|---|---|---|
| `latest_snapshot` | The four full tables: branches, employees, products, merchant_categories | Keep only the newest load, because every run copies the table whole |
| `latest_version` | Every incremental table: customers, accounts, transactions and the rest | Keep the newest version of each key, by updated_at |

Walk through one customer to make it concrete.

![Three Bronze rows for one customer, one Silver row](img/sv-3.png)

The code is a window function. It numbers the rows of each customer from newest to oldest, then keeps number one.

```python
def latest_version(df, keys, order_col="updated_at"):
    w = Window.partitionBy(*keys).orderBy(
        F.col(order_col).desc_nulls_last(), F.col("_ingested_at").desc_nulls_last())
    return (df.withColumn("_rn", F.row_number().over(w))
              .filter(F.col("_rn") == 1)
              .drop("_rn"))
```

Say it in words: "Group the rows by customer. Sort each group newest first. Keep the first one." The second sort column breaks a tie when two rows share an updated_at.

Both helpers are already in the setup cell of every notebook, so you read them once and use them everywhere.
