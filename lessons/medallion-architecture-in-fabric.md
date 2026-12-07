---
title: Medallion architecture in Fabric
tag: Fabric
date: 2026-12-07
summary: Bronze, Silver and Gold in simple words, and how to set them up in Fabric.
---

![Bronze, Silver, Gold layers](img/h-medallion.png)

## Before you start

- You know what a lakehouse and a Delta table are.

## The idea in plain words

Imagine washing vegetables. First you collect them from the farm (dirty). Then you wash and cut them. Then you cook a meal. Data is the same, in three steps.

![Bronze, Silver, Gold](img/b-medallion.png)

| Layer | What is in it | Who uses it |
|---|---|---|
| Bronze | An exact copy of what arrived. Dirty. Never changed. | Data engineers |
| Silver | Clean, correct data. Bad rows flagged. Duplicates removed. | Engineers and analysts |
| Gold | Tables built for reports: facts and dimensions. | Managers and Power BI |

## The golden rule

**Never edit Bronze.** If you find a bug in Silver, fix the code and run Silver again. Bronze is your safety copy. You can always start again from it.

## How to set it up in Fabric

You can use one lakehouse per layer, or one lakehouse with three schemas. Beginners find **one lakehouse per layer** easy to understand.

1. Make a workspace, for example `bank-project`.
2. Make three items: `lh_bronze`, `lh_silver`, and a warehouse `wh_gold`.
3. A pipeline loads data into **lh_bronze**.
4. A notebook reads **lh_bronze** and writes clean tables into **lh_silver**.
5. SQL or a notebook reads **lh_silver** and builds tables in **wh_gold**.
6. A Power BI semantic model reads **wh_gold**.

## What to add in Bronze

Always add three extra columns when you load data. They make life easier when something goes wrong:

- `_ingested_at`: when the row arrived
- `_source_file`: which file it came from
- `_pipeline_run_id`: which run loaded it

## Words you will hear

| Word | Simple meaning |
|---|---|
| Bronze | Raw layer. Do not change. |
| Silver | Clean layer. |
| Gold | Business layer for reports. |
| Fact table | A table of events with numbers, like payments. |
| Dimension table | A table that describes things, like customers. |

## Where you use this in the projects

- The whole [bank project](https://maktratech.com/#/post/proj-00-overview) is built in these three layers.
- [Silver design](https://maktratech.com/#/post/proj-08-silver-design) shows the rules for cleaning.

## Check yourself

Try to answer first. Then open the answer.

??? Why keep Bronze unchanged?
So you can always rebuild Silver and Gold from the original data.
???

??? What goes in Gold?
Tables ready for reports: facts and dimensions.
???

??? Name three useful extra columns in Bronze.
_ingested_at, _source_file and _pipeline_run_id.
???
