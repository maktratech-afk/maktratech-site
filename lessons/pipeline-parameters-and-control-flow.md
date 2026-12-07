---
title: Pipeline parameters and control flow
tag: Fabric
date: 2026-12-07
summary: Make one pipeline work for many tables, with parameters, ForEach and If.
---

## Before you start

- You built a Copy activity (see "Copy activity and ingestion patterns").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Imagine you have 14 tables to load. You do not build 14 pipelines. You build **one** pipeline that gets a list of tables and repeats the same copy for each one. This uses **parameters** and **control flow** activities.

![Lookup, ForEach and If](img/b-pipeline-control.png)

## The main pieces

| Piece | What it does |
|---|---|
| **Parameter** | A value you give to the pipeline when it starts, like a table name |
| **Variable** | A value the pipeline can change while it runs |
| **Lookup** | Reads rows from a table or file, for example a list of tables to load |
| **ForEach** | Repeats the steps inside it for every item in a list |
| **If Condition** | Runs one branch when something is true, another when it is false |
| **Switch** | Like If, but with many choices |
| **Set variable** | Saves a value for later |

## Steps: a ForEach over a list of tables

1. Make a small table `control_tables` with one column `table_name` and a few rows.
2. Make a pipeline. Add a **Lookup** activity. Point it to `control_tables`. **Untick** "First row only", so you get all rows.
3. Add a **ForEach** activity. Connect it after Lookup (drag the green success arrow).
4. In ForEach, open **Settings**. In **Items** click **Add dynamic content** and type: `@activity('Lookup1').output.value`
5. Click the **pencil** inside ForEach to open its inside.
6. Add a **Copy data** activity. In the source, use dynamic content for the table: `@item().table_name`
7. Save and Run. Watch each table copy one by one (or in parallel, if you set a batch count).

## Parameters

1. Click an empty spot on the pipeline canvas. Open the **Parameters** tab.
2. Add a parameter, for example `run_date` of type String.
3. Use it anywhere with dynamic content: `@pipeline().parameters.run_date`

## An If example

Add **If Condition** and write the expression: `@greater(activity('Lookup1').output.count, 0)`. Put a Copy in the **True** branch. Put nothing (or a log) in the **False** branch.

## Good habits

- Keep the control list in a **table**. Adding a table to load is then one new row, not a new pipeline.
- Give activities clear names, like `Lookup_table_list`. The expression refers to the name.
- Handle failure: add a path from an activity's red **fail** arrow to a notification.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Parameter | A value you pass in when the pipeline starts. |
| Dynamic content | An expression that is worked out when the pipeline runs. |
| @item() | The current item inside a ForEach. |

## Where you use this in the projects

- [Bronze: core banking](https://maktratech.com/#/post/proj-05-bronze-core-banking) uses a control table with ForEach.
- [Bronze 1: the incremental load](https://maktratech.com/#/post/proj-05-bronze-core-banking) shows the bank pipelines and their control table.

## Check yourself

Try to answer first. Then open the answer.

??? Why use a control table and ForEach?
One pipeline loads many tables. Adding a table is just adding a row.
???

??? How do you get the current item inside ForEach?
@item(), for example @item().table_name.
???

??? Where do you set pipeline parameters?
Click an empty spot on the canvas and open the Parameters tab.
???
