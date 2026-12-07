---
title: Lakehouse vs warehouse: how do you choose?
tag: Interview
date: 2026-12-07
summary: A clear way to choose, with four questions and a model answer.
---

## The question

> Interview: "When would you use a lakehouse and when would you use a warehouse in Fabric?"

## What the interviewer wants to hear

That you do not just recite features. You ask about the data, the people and the skills, then pick, and you know they can be used together.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I ask four questions. **One:** what is the shape of the data? If it is raw files, JSON or messy data, I start in a lakehouse. **Two:** who works with it? If the team is Python and Spark people, lakehouse. If the team lives in T-SQL with stored procedures, warehouse. **Three:** do I need to update single rows with SQL? A lakehouse SQL endpoint is read only, so for full T-SQL writes I use a warehouse. **Four:** what is the output for? Final reporting tables are often a warehouse. In many projects I use **both**: Bronze and Silver in a lakehouse, Gold in a warehouse, because they share OneLake and I can query across them."

## The comparison table

| | Lakehouse | Warehouse |
|---|---|---|
| Data | Files and tables | Tables |
| Main tools | Spark, notebooks | T-SQL |
| SQL write | Through Spark. SQL endpoint is read only | Full DML |
| Typical use | Raw and cleaned layers | Gold, serving layer |

## A quick decision flow

1. Raw files or semi-structured data? **Lakehouse.**
2. Team is T-SQL only, and needs INSERT, UPDATE, DELETE and procedures? **Warehouse.**
3. Both worlds in one project? **Lakehouse for Bronze and Silver, warehouse for Gold.**

## Follow-up questions

??? Can you query both together?
Yes. Use a three-part name like `lakehouse.dbo.table` in the same workspace. For another workspace, create a shortcut.
???

??? Both store data in OneLake. So what is really different?
The engine and the skills. Both use Delta files. The lakehouse is driven by Spark and has a read-only SQL endpoint. The warehouse is driven by T-SQL and allows full writes.
???

??? Which is cheaper?
It depends on the work. Both use your capacity. Choose by workload and skills, not by price.
???

## Mistakes to avoid

- Saying "lakehouse is for big data and warehouse is for small data". That is not accurate.
- Forgetting the read-only SQL endpoint.
- Forgetting that both can be used together.

See also: [Lakehouse or warehouse?](https://maktratech.com/#/post/lakehouse-or-warehouse) and [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star).
