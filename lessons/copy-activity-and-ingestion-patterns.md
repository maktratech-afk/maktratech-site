---
title: Copy activity and ingestion patterns
tag: Fabric
date: 2026-12-07
summary: Move data from a database or file into a lakehouse with a pipeline, one click at a time.
---

![A data pipeline moving data](img/h-pipeline.png)

## Before you start

- A workspace and a lakehouse (see earlier lessons).
- A file to copy. You can use any small CSV file.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **pipeline** is a list of steps. The most common step is **Copy data**. It reads from a source and writes to a destination.

![The Copy activity](img/b-copy.png)

## Steps: copy a CSV file into a lakehouse table

1. Open your lakehouse. Next to **Files**, click **...** and choose **Upload > Upload files**. Upload a small CSV file.
2. Go back to the workspace. Click **+ New item** and choose **Data pipeline**. Name it `pl_copy_demo`.
3. On the canvas click **Copy data assistant** (or add a **Copy data** activity).
4. **Source:** choose **Lakehouse**, pick your lakehouse, choose the CSV file under **Files**.
5. **Destination:** choose **Lakehouse**, pick the same lakehouse, choose **Tables**, give a new table name like `customers_copy`.
6. Check the column list. Click **Save + Run**.
7. When the run is green, open the lakehouse and refresh **Tables**. Your table is there.

## The three ways to load data

| Pattern | How it works | When to use |
|---|---|---|
| Full load | Copy everything every time | Small tables |
| Incremental load | Copy only new or changed rows (use a "last loaded" value, a watermark) | Big tables |
| File drop | Copy new files from a folder, once each | Files from partners |

## What can go wrong

- The pipeline fails. Open **Monitor**, find the run, click the red activity, read the error text.
- A column has the wrong type. Open the **Mapping** tab and fix the type.
- You run the same load twice and get duplicates. Plan for this. Use overwrite, or a watermark.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Pipeline | A list of steps that runs on a schedule or on click. |
| Activity | One step in a pipeline. |
| Source / Destination | Where data comes from, and where it goes. |
| Watermark | A saved "I loaded up to here" value. |

## Where you use this in the projects

- [Bronze: core banking](https://maktratech.com/#/post/proj-05-bronze-core-banking) loads 14 tables with a control table and a watermark.
- [Bronze files](https://maktratech.com/#/post/proj-06-bronze-files) loads each file only once.

## Check yourself

Try to answer first. Then open the answer.

??? What does a Copy activity do?
It reads data from a source and writes it to a destination.
???

??? Why use an incremental load?
It copies only new or changed rows, so it is faster and cheaper than copying everything.
???

??? A run failed. Where do you start?
Monitor. Open the run and read the error on the failed activity.
???
