---
title: Eventstreams
tag: Fabric
date: 2026-12-07
summary: Catch live events in Fabric and send them to a lakehouse, Eventhouse or alert.
---

![A live stream of events](img/h-eventstream.png)

## Before you start

- A workspace on a Fabric capacity.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Normal pipelines run once an hour or once a day. But a card payment, a sensor reading or a click happens **right now**. An **Eventstream** catches these events as they happen and sends them where you want.

![Eventstream](img/b-eventstream.png)

## Steps: make an Eventstream

1. In your workspace click **+ New item**, then **Eventstream**.
2. Name it `es_demo`. Click **Create**.
3. Click **Add source**. For learning, choose **Sample data** (for example a bike or stock sample). You can also choose **Custom endpoint** to send your own events from code.
4. Click **Add destination** and choose **Lakehouse** (to keep events as a table) or **Eventhouse** (for fast live queries).
5. Click **Publish**.
6. Look at the **Data preview** at the bottom. New events appear every few seconds.

## What is an Eventhouse?

An **Eventhouse** is a database made for live data. You ask it questions in **KQL** (Kusto Query Language). Example:

```text
SampleTable
| where Speed > 50
| summarize count() by bin(Timestamp, 1m)
```

Read it top to bottom: take the table, keep fast rows, count by minute.

## Activator: alerts without code

**Activator** watches the stream and acts. For example: "if a card is used 5 times in one minute, send me an email."

## Words you will hear

| Word | Simple meaning |
|---|---|
| Event | One small record of something that happened. |
| Stream | Events arriving all the time. |
| KQL | A query language for live data. |
| Activator | A tool that sends an alert when a rule is true. |

## Where you use this in the projects

- [Real-time](https://maktratech.com/#/post/proj-13-realtime) streams card authorisations and raises a fraud alert.
- The Kafka lessons can send their stream to Fabric: [Kafka to Fabric](https://maktratech.com/#/post/kf-04-kafka-to-fabric).

## Check yourself

Try to answer first. Then open the answer.

??? What is the difference between a pipeline and an Eventstream?
A pipeline runs in batches on a schedule. An Eventstream handles events as they arrive.
???

??? What language do you use in an Eventhouse?
KQL.
???

??? What does Activator do?
It watches data and sends an alert or starts an action when a rule becomes true.
???
