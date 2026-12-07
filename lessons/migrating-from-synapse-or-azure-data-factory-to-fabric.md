---
title: Migrating from Synapse or Azure Data Factory to Fabric
tag: Interview
date: 2026-12-07
summary: A calm, phased plan with risks, and what to keep where it is.
---

## The question

> Interview: "A company runs Azure Synapse and Azure Data Factory. They want to move to Fabric. How do you plan it?"

## What the interviewer wants to hear

A phased, low-risk plan. A strong answer says "not everything has to move at once" and "check feature gaps first".

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I treat it as a project in phases, not a switch. **Phase 1, assess:** list everything: pipelines, Spark notebooks, SQL pools, datasets, triggers, linked services, security, and who uses what. Check each item against what Fabric supports today, and note gaps. **Phase 2, land the data:** the storage is often ADLS already, so I use **shortcuts** to see it in OneLake without copying. **Phase 3, move by workload:** start with low-risk ones. Spark notebooks usually move with small changes. Pipelines can be rebuilt or upgraded using Microsoft's migration tools. The SQL pool moves to a Fabric warehouse with a plan for T-SQL differences. **Phase 4, run in parallel:** compare outputs of the old and new for a few weeks. **Phase 5, cut over and retire,** with a rollback plan."

> Note: Microsoft adds migration tools and features often. Always check the current "migration" pages on Microsoft Learn before you promise a client something.

## What maps to what (typical)

| Today | In Fabric |
|---|---|
| ADLS Gen2 data | Shortcuts or the same lake, with Delta tables |
| Synapse Spark notebooks | Fabric notebooks |
| Synapse dedicated SQL pool | Fabric warehouse |
| Synapse serverless SQL | Lakehouse SQL analytics endpoint |
| ADF pipelines | Fabric data pipelines (some activities differ) |
| Mapping data flows | Dataflows Gen2 or Spark |
| Power BI datasets | Semantic models, Direct Lake where fit |

## Risks to mention

- Some **activities, connectors or features** may not exist in Fabric yet.
- **T-SQL differences** (for example enforced keys, some commands).
- **Security model** is different: workspace roles and item permissions.
- **Cost model** changes to capacity.
- **People skills** and change management.

## Steps for a first pilot

1. Choose one domain with moderate size and low risk.
2. Shortcut its data. Rebuild one pipeline and one notebook.
3. Compare results with the old system (row counts, totals).
4. Measure capacity use. Write down the lessons.
5. Use the lessons to plan the next waves.

## Follow-up questions

??? Do you have to move everything?
No. ADF can still run and call Fabric, and some workloads can stay where they are for a long time.
???

??? How do you prove the new system is correct?
Run both in parallel and reconcile row counts and key totals, then get business users to sign off.
???

## Mistakes to avoid

- Promising a "lift and shift" with no gaps.
- Forgetting the people and the cost side.

See also: [Where to orchestrate](https://maktratech.com/#/post/where-to-orchestrate) and [Shortcuts](https://maktratech.com/#/post/shortcuts).
