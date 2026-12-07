---
title: Where to orchestrate
tag: Fabric
date: 2026-12-07
summary: Pipeline, notebook, Airflow or something else? A simple way to choose.
---

## Before you start

- You know what a pipeline is (see "Copy activity and ingestion patterns").

## The idea in plain words

**Orchestration** means deciding what runs first, what runs next, what to do when something fails, and when to run it all. Fabric gives you more than one place to do this.

## The choices

| Tool | Best for | Weak at |
|---|---|---|
| **Data pipeline** | Most jobs. Copy, run a notebook, then a stored procedure, with a schedule and alerts | Very complex custom logic |
| **Notebook with notebookutils** | Running a few notebooks in order, with code control | Moving data from many sources |
| **Apache Airflow job** (in Fabric) | Teams that already use Airflow and want DAGs in Python | Needs Airflow skills |
| **Outside tools** (Azure Data Factory, Airflow on your own server) | You already have them and want to keep them | Extra cost and extra login |

## A simple rule

1. **Start with a data pipeline.** It is visual, has retries, schedules and alerts.
2. Use a **notebook that calls other notebooks** when your steps are all code.
3. Pick **Airflow** only if your team already thinks in DAGs.
4. Keep **one master pipeline** that calls child pipelines. Do not scatter schedules everywhere.

## A good shape

```text
pl_master_daily   (one schedule, one place to look when it fails)
  |-- pl_ingest_bronze   (copy data in)
  |-- nb_silver_build    (clean data)
  |-- pl_gold_load       (build Gold, refresh the model)
```

## Words you will hear

| Word | Simple meaning |
|---|---|
| Orchestration | Controlling the order and timing of jobs. |
| DAG | A list of tasks with an order and no loops. |
| Master pipeline | One pipeline that starts all the others. |

## Where you use this in the projects

- [Bronze 1: the incremental load](https://maktratech.com/#/post/proj-05-bronze-core-banking) shows the bank pipelines and their control table.
- [Airflow reliability](https://maktratech.com/#/post/kf-08-airflow-reliability) shows the Airflow way.

## Check yourself

Try to answer first. Then open the answer.

??? What is the usual first choice in Fabric?
A data pipeline.
???

??? Why use one master pipeline?
You have one schedule and one place to look when something fails.
???

??? When would you pick Airflow?
When your team already uses Airflow and prefers DAGs in Python.
???
