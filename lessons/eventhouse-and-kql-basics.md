---
title: Eventhouse and KQL basics
tag: Fabric
date: 2026-12-07
summary: Store live data in an Eventhouse and ask questions with KQL, one line at a time.
---

## Before you start

- You know what an Eventstream is (see "Eventstreams").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

An **Eventhouse** is a database built for data that arrives all the time: logs, clicks, sensor readings, card payments. Inside it you make a **KQL database**. You ask questions in **KQL** (Kusto Query Language). KQL reads like a pipe: start with a table, then pass the rows through one step after another using the `|` sign.

## Steps: make one and load sample data

1. In your workspace click **+ New item**, then **Eventhouse**. Name it `eh_demo`.
2. A KQL database with the same name is made inside.
3. Click **Get data** and choose **Sample** (for example the bike or stocks sample). Follow the screens and finish.
4. Click **Explore your data** (or **Query**) to open the query window.

## Your first queries

Look at some rows:

```text
SampleTable
| take 10
```

Keep only some rows:

```text
SampleTable
| where Speed > 50
```

Pick columns:

```text
SampleTable
| project Timestamp, Speed
```

Count by minute:

```text
SampleTable
| summarize Total = count() by bin(Timestamp, 1m)
| order by Timestamp asc
```

Draw a chart:

```text
SampleTable
| summarize avg(Speed) by bin(Timestamp, 5m)
| render timechart
```

Only the last hour:

```text
SampleTable
| where Timestamp > ago(1h)
```

Run a query by pressing **Run** or **Shift + Enter**.

## The words to learn first

| KQL word | Meaning | SQL friend |
|---|---|---|
| `take` | Any N rows | `TOP` / `LIMIT` |
| `where` | Filter | `WHERE` |
| `project` | Choose columns | `SELECT` |
| `summarize ... by` | Group and total | `GROUP BY` |
| `order by` | Sort | `ORDER BY` |
| `ago(1h)` | One hour before now | `DATEADD` |

## Good to know

- You can set a **retention policy** (how long data is kept) and a **caching policy** (how much recent data is kept on fast storage).
- You can switch on **OneLake availability** so the same data is also visible as Delta tables for Spark, SQL and Power BI.
- Queries are very fast on huge amounts of time data. That is what it is made for.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Eventhouse | A home for live and time-based data. |
| KQL database | The database inside an Eventhouse. |
| KQL | Kusto Query Language. |
| Retention | How long data is kept. |

## Where you use this in the projects

- [Real-time](https://maktratech.com/#/post/proj-13-realtime) streams card authorisations into an Eventhouse.

## Check yourself

Try to answer first. Then open the answer.

??? What does the | sign do in KQL?
It passes the rows from one step to the next.
???

??? Which KQL word is like GROUP BY?
summarize ... by.
???

??? How do you see only the last hour of data?
where Timestamp > ago(1h).
???
