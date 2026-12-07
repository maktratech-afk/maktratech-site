---
title: Real-time dashboards
tag: Fabric
date: 2026-12-07
summary: Build a dashboard that updates by itself from KQL queries.
---

## Before you start

- An Eventhouse with data (see "Eventhouse and KQL basics").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **Real-Time dashboard** is a page of **tiles**. Each tile is the result of one KQL query: a chart, a number or a table. The page refreshes by itself, even every few seconds. It is good for watching what is happening **now**.

## Steps: make your first dashboard

1. In your workspace click **+ New item**, then **Real-Time Dashboard**. Name it `rtd_demo`.
2. Click **Add data source** and choose your KQL database.
3. Click **New tile**.
4. In the query box type:

```text
SampleTable
| summarize Total = count() by bin(Timestamp, 1m)
| render timechart
```

5. Click **Run**, then **Add visual** and choose **Time chart**. Click **Apply changes**.
6. Add a second tile with a single number:

```text
SampleTable
| where Timestamp > ago(5m)
| summarize Events_last_5_min = count()
```

7. Choose the visual type **Stat** (a big number).
8. Click **Save**.

## Make it refresh

1. At the top click **Auto refresh**.
2. Set it **on** and choose the minimum interval, for example 30 seconds.

## Add a filter (a parameter)

1. Click **Manage**, then **Parameters**, then **+ Add**.
2. Make a **time range** parameter (it is built in). Use it in your query like this:

```text
SampleTable
| where Timestamp between (_startTime .. _endTime)
```

Now the person viewing can change the time range at the top.

## Real-Time dashboard or Power BI?

| | Real-Time dashboard | Power BI report |
|---|---|---|
| Speed of data | Seconds | Minutes or as the model refreshes |
| Built with | KQL | Drag and drop, DAX |
| Best for | Watching live operations | Business reporting and analysis |

You can use both: live view on a wall screen, deeper analysis in Power BI.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Tile | One chart or number on the dashboard. |
| Parameter | A filter box the viewer can change. |
| Auto refresh | The dashboard reloads by itself. |

## Where you use this in the projects

- [Real-time](https://maktratech.com/#/post/proj-13-realtime) shows a live fraud view.

## Check yourself

Try to answer first. Then open the answer.

??? What is behind each tile?
One KQL query.
???

??? How do you make a dashboard refresh by itself?
Turn on Auto refresh and choose the interval.
???

??? When is Power BI a better choice?
For business reporting and deeper analysis that does not need second-by-second data.
???
