---
title: The Capacity Metrics app
tag: Fabric
date: 2026-12-07
summary: See which items use your capacity, and when, so you can find the cause of slowness.
---

## Before you start

- You are a capacity admin.
- A capacity (see "Capacity, SKUs and cost").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Your capacity gives you a fixed amount of power each moment, measured in **Capacity Units (CU)**. Every job uses some. The **Fabric Capacity Metrics app** is a free Power BI app from Microsoft. It shows which items used how many CU, and at what time.

## Steps: install it

1. In the Fabric or Power BI service, click **Apps**, then **Get apps**.
2. Search **Microsoft Fabric Capacity Metrics**. Click **Get it now**.
3. Open the app. On first start, it asks for a **connection**: pick your capacity name and the workspace for the app.
4. Wait for the first data load (it can take a little time).

## Steps: read it

1. Choose your **capacity** at the top.
2. On the first page you see the **CU usage over time** chart, with separate parts for **interactive** and **background** work.
3. Look for **spikes** and find the time.
4. Click the spike or open the **Compute** page. It lists items with the CU used.
5. Sort by CU and look at the top five items.
6. Check the **Throttling** or **Overages** tab to see if you went past the limit.

## Questions the app answers

| Question | Where to look |
|---|---|
| Which item uses the most? | Compute page, sort by CU |
| When does the heavy load hit? | Usage over time chart |
| Are users being slowed? | Throttling chart |
| Is the capacity too small or too large? | Average use vs limit across days |

## What to do next

- A **big notebook at 9 am** every day? Tune it or move it to the night.
- A **semantic model refreshed every 10 minutes** for nobody? Slow it down.
- All usage steady near the limit? Plan for a **bigger SKU** or spread the work.

## Words you will hear

| Word | Simple meaning |
|---|---|
| CU | Capacity Unit: the measure of compute power. |
| Interactive | Work started by a person, like opening a report. |
| Background | Scheduled work, like refreshes and pipelines. |

## Check yourself

Try to answer first. Then open the answer.

??? What does the Capacity Metrics app measure?
How many Capacity Units each item and time period used.
???

??? What two kinds of work does it separate?
Interactive and background.
???

??? Name one action after finding a heavy item.
Tune it, move it to quieter hours, or reduce how often it runs.
???
