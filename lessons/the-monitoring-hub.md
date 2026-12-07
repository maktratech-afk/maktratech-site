---
title: The monitoring hub
tag: Fabric
date: 2026-12-07
summary: One page that shows every run in your tenant: what ran, how long it took, and why it failed.
---

## Before you start

- At least one pipeline or notebook has run.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

The **Monitor** page (also called the **monitoring hub**) lists the runs of pipelines, notebooks, dataflows, Spark jobs, semantic model refreshes and more. It is the first place to look when something is slow or red.

## Steps: a tour

1. Click **Monitor** in the left menu.
2. You see a table of runs. Columns include **Name**, **Type**, **Status**, **Start time**, **Duration**, **Submitted by**.
3. Click **Filter** and pick: status (Failed), item type (Pipeline), time range (Last 24 hours).
4. Click **Column options** to add or remove columns.
5. Click the **...** on a row and choose **View detail**.

## Steps: find out why a pipeline failed

1. Filter by **Status = Failed**.
2. Click the run name.
3. You see every activity with a status. Click the red one.
4. Click the **output** or **error** link. Read the message. Copy the **Run ID** and **Activity run ID** into your ticket.
5. Fix the cause and click **Rerun** (you can choose to start from the failed activity).

## Steps: find out why a notebook is slow

1. Filter by type **Notebook** or **Spark**.
2. Open the run and then **Spark monitoring**.
3. Look at the **Jobs** and **Stages**. A stage that takes most of the time shows you where to fix.
4. Compare with the same notebook on an earlier day.

## Keep history longer

The hub shows recent history only (about 30 days). For longer history, send the run data to your own table. A pipeline can write the run ID, status and duration into a log table at the end.

## A weekly habit

Each Monday: filter **Failed** for the last 7 days. Look for repeats. A job that fails once a week is a real problem, not bad luck.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Monitoring hub | The page that lists all runs. |
| Run ID | The unique number of one run. |
| Duration | How long a run took. |

## Where you use this in the projects

- [Bronze 1: the incremental load](https://maktratech.com/#/post/proj-05-bronze-core-banking) shows the bank pipelines and their control table.

## Check yourself

Try to answer first. Then open the answer.

??? Where do you look first when a pipeline is red?
The Monitor page. Open the run and the failed activity.
???

??? What should you copy into a support ticket?
The pipeline name, the run ID and the error message.
???

??? How can you keep history longer than the hub shows?
Write run results to your own log table.
???
