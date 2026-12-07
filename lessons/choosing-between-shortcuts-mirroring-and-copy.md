---
title: Choosing between shortcuts, mirroring and copy
tag: Interview
date: 2026-12-07
summary: Three ways to bring data into Fabric, and how to pick one in an interview.
---

## The question

> Interview: "We have data in an Azure SQL database and in an S3 bucket. Would you use shortcuts, mirroring or a copy pipeline?"

## What the interviewer wants to hear

That you compare options against freshness, change, cost and effort, and do not have a single favourite.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"It depends on four things: **what source**, **how fresh**, **do I need to change the data on the way**, and **how much effort**. For the **S3 bucket** with files, a **shortcut** is the simplest. There is no copy and no pipeline, and I see new files at once. For the **Azure SQL database**, if I need near real time data and a plain copy is fine, **mirroring** is the best, because there is no pipeline to build and the source is not hit by reports. If I need to **shape the data on the way**, load from many sources, or the source is not supported by mirroring, I use a **Copy activity**. Often I combine them: mirror or shortcut to land the data, then use notebooks to build Silver and Gold."

## The comparison

| | Shortcut | Mirroring | Copy pipeline |
|---|---|---|---|
| Copies data? | No | Yes, kept in sync | Yes, on schedule |
| Freshness | Always current | Near real time | As often as you schedule |
| Change data on the way | No | No | Yes |
| Sources | A set of storage and Fabric sources | A set of databases | Very many |
| Effort | Lowest | Low | Highest |
| Load on the source | Reads on demand | Light, continuous | During the run |

## A simple decision

1. Files in supported storage, no need to change them? **Shortcut.**
2. Supported database, want a live copy? **Mirroring.**
3. Anything else, or you need to change the data? **Copy pipeline.**

## Follow-up questions

??? What is the risk of a shortcut to S3?
You depend on the other system for speed and availability. Also there can be network fees on the other cloud. If you need heavy, repeated reads, consider a copy.
???

??? Why not use mirroring for everything?
It supports a fixed list of sources and does not change the data. Some sources are not supported.
???

??? Where do transformations happen after mirroring?
In Silver and Gold, with notebooks or SQL, reading the mirrored tables.
???

## Mistakes to avoid

- Choosing a tool before asking about the source and the freshness.
- Forgetting that mirroring and shortcuts do not change data.

See also: [Shortcuts](https://maktratech.com/#/post/shortcuts), [Mirroring](https://maktratech.com/#/post/mirroring) and [Copy activity and ingestion patterns](https://maktratech.com/#/post/copy-activity-and-ingestion-patterns).
