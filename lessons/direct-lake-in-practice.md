---
title: Direct Lake in practice
tag: Power BI
date: 2026-12-07
summary: A checklist to build, refresh and fix a Direct Lake model that works well.
---

## Before you start

- Read "Direct Lake explained".
- Gold Delta tables in a lakehouse or warehouse.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Direct Lake is simple to start and easy to get wrong. Follow this checklist so the first report is fast.

## Before you build: prepare the tables

1. **Star schema.** Facts and dimensions in Delta.
2. **Integer keys** in the relationship columns.
3. **Run OPTIMIZE** on big tables. Use **V-Order** for tables read by Power BI.
4. **Avoid thousands of tiny files.** Fix the load to write fewer, larger files.
5. **Drop columns** that no report needs.

## Steps: build the model

1. In the lakehouse click **New semantic model**.
2. Choose only the tables you need.
3. Open **Open data model**. Add **relationships** (one to many, single direction).
4. Add **measures**.
5. **Hide** key columns and tables that readers do not need.
6. Click **New report** and test.

## Keep it fresh

| Method | When |
|---|---|
| Automatic updates (follow the lakehouse) | Simple projects |
| A **Semantic model refresh** activity at the end of the pipeline | Best: data and model change together |
| Manual **Refresh now** | Testing |

A refresh in Direct Lake is **reframing**: it only moves to the newest Delta version. It is quick.

## Watch for fallback and limits

Some Direct Lake models can fall back to DirectQuery (it still works, slower) when:

- the data is too big for the capacity size,
- a view or a feature is used that is not supported,
- security is defined on the SQL side in a way that needs it.

How to check: use **Performance Analyzer** in the report, or the **Direct Lake** information in the model's settings. If you see DirectQuery mode used, find the reason on the Microsoft Learn page for your Direct Lake type.

## Steps: warm up

1. The first query after a quiet time can be slower, because columns are loaded into memory.
2. Run a few key queries after a refresh (a small pipeline notebook step can do this) so the first user does not wait.

## Common problems and fixes

| Problem | Likely cause | Fix |
|---|---|---|
| Report is slow | Many small files | Run OPTIMIZE and fix the load |
| Numbers old | Model not reframed | Add a refresh activity to the pipeline |
| A table cannot be added | Not a Delta table, or an unsupported type | Convert or use a supported type |
| Over memory limit | Too many columns or rows for your SKU | Remove columns, partition, or scale up |

## Words you will hear

| Word | Simple meaning |
|---|---|
| Reframing | Moving the model to the newest Delta version. |
| Fallback | Switching to DirectQuery when needed. |
| Warm up | Run a few queries so data is already in memory. |

## Where you use this in the projects

- [Gold model and report](https://maktratech.com/#/post/proj-11-gold-model-report) builds the model.
- [Power BI build](https://maktratech.com/#/post/proj-12-powerbi-build) shows the report on top.

## Check yourself

Try to answer first. Then open the answer.

??? What is the best way to keep a Direct Lake model fresh with the load?
Add a Semantic model refresh activity at the end of the pipeline.
???

??? What does a fallback mean?
The query runs in DirectQuery mode and is slower.
???

??? Name two ways to speed a slow Direct Lake report.
Run OPTIMIZE and fix small files, and remove unused columns.
???
