---
title: Project overview: build a Retail Banking Data Platform on Fabric
tag: Project
date: 2026-12-07
summary: What you will build, what you need first, the order of the lessons and a glossary for beginners.
---

## What you will build

A working **Retail Banking Data Platform** on Microsoft Fabric, from an empty account to a Power BI report and a live fraud alert. It is the same shape of project a data engineer meets at a bank, and you build every layer yourself.

![The platform you will build: sources, Bronze, Silver, Gold and serving](img/arch.png)

| Layer | Question it answers | You build it with |
|---|---|---|
| Sources | Where does the data start? | PostgreSQL, CSV, JSON and Excel files, a REST API and a card stream |
| Bronze | What did the source send us? | Data pipelines, Dataflow Gen2, a shortcut, a control database |
| Silver | What is actually true? | PySpark notebooks, de-duplication, SCD Type 2, data quality flags |
| Gold | What does the business want to see? | A star schema in a Fabric Warehouse |
| Serving | How does someone get the right answer? | A semantic model, Power BI, Excel, a real-time dashboard, a data agent |

The data is synthetic. It does not belong to any real bank or person, and card numbers are masked.

## Who this is for

- **Beginners:** every step says where to click and what you should see. If a word is new, check the glossary below.
- **Experienced engineers:** the design reasons are explained (watermarks, surrogate keys, SCD2, Direct Lake), so you can defend them in an interview.

## Prerequisites for the whole project

> Important: Gather everything on this list before you start Lesson 1. Missing one item is the most common reason people get stuck halfway.

- A **Windows laptop or PC** that you can leave switched on while pipelines run. The labs use Command Prompt and a gateway installed on the same machine as the database.
- A **personal email address** (Gmail is fine). Lesson 1 shows how to turn it into a Fabric trial.
- A **phone** for verification codes.
- **Microsoft Edge or Chrome**, plus an InPrivate or Incognito window.
- An **Azure account**. A card may be needed only if you must create a new one. Lesson 1 lists the options, including a no-card route for students.
- **PostgreSQL** installed, with the password of the `postgres` user known.
- **Python 3** (the labs used 3.11) with `pip` working.
- **DBeaver or pgAdmin** to run SQL against PostgreSQL.
- The **banking_source_data** package (about 40 MB zipped, 180 MB unzipped). [Download banking_source_data.zip](https://drive.google.com/file/d/1YtziCCkUs7iFkaYQTw4sFueC8_VK76bS/view) (Google Drive).
- **Basic SQL**: you can read a SELECT with a JOIN. You do not need Spark or Fabric experience.

## Skills you will practise

| Skill | Where |
|---|---|
| Incremental loading with a control table and watermarks | Bronze 1 |
| Landing files with a file log (only new files are loaded) | Bronze 2 |
| Dataflow Gen2 and unpivoting Excel | Bronze 3 |
| REST API ingestion and scheduling | Bronze 3 |
| PySpark window functions, type casting, JSON parsing | Silver |
| Slowly Changing Dimensions (SCD Type 2) | Silver |
| Data quality flags instead of silent deletes | Silver |
| Star and galaxy schema design, surrogate keys | Gold 1 |
| Direct Lake semantic model, DAX measures | Gold 2 and Power BI build |
| Eventstream, Eventhouse and KQL | Real-time |
| Fabric data agent | Gold 4 |

## The path, in order

Follow the lessons in this order. Each one starts with its own prerequisites.

1. [Get a Fabric account and trial](#/post/proj-01-account-setup)
2. [Fabric overview: what it is and how it is organised](#/post/proj-02-fabric-overview)
3. [The seven data sources](#/post/proj-03-data-sources)
4. [Set up the PostgreSQL source and the simulator](#/post/proj-04-core-banking-source)
5. [Bronze 1: workspace and the incremental PostgreSQL load](#/post/proj-05-bronze-core-banking)
6. [Bronze 2: holidays, credit bureau files, CRM complaints](#/post/proj-06-bronze-files)
7. [Bronze 3: Excel, REST API, master pipeline and schedule](#/post/proj-07-bronze-excel-api)
8. [Silver 1: what Silver fixes and the two dedupe rules](#/post/proj-08-silver-design)
9. [Silver 2: build the 21 Silver tables](#/post/proj-09-silver-build)
10. [Gold 1: the star schema](#/post/proj-10-gold-star)
11. [Gold 2: semantic model, Power BI and Excel](#/post/proj-11-gold-model-report)
12. [Power BI report build sheet](#/post/proj-12-powerbi-build)
13. [Gold 3: the real-time card stream](#/post/proj-13-realtime)
14. [Gold 4: the data agent and reference](#/post/proj-14-data-agent)
15. [How to present this project in an interview](#/post/proj-15-interview-story)

## Key words in plain English

| Word | Meaning |
|---|---|
| Tenant | Your organisation inside Microsoft Entra ID. Fabric lives inside one. |
| Capacity | The pool of compute your workspaces use. The trial gives you one for 60 days. |
| Workspace | A folder-like container for everything in one project. |
| Lakehouse | Storage for files and tables, queried with Spark or SQL. |
| Warehouse | A SQL database engine on the same open storage. |
| Pipeline | A drag-and-drop workflow that moves data. |
| Notebook | A page of code (here PySpark) that reshapes data. |
| Medallion | The Bronze, Silver, Gold pattern: raw, cleaned, business-ready. |
| Watermark | A bookmark that remembers how far an incremental load got. |
| Surrogate key | A key you invent (1, 2, 3...) instead of using the source system's own id. |
| SCD Type 2 | Keeping old versions of a row with valid-from and valid-to dates. |
| Star schema | Facts (measurements) in the middle, dimensions (descriptions) around the edge. |
| Semantic model | One agreed definition of relationships and measures for reports. |
| Direct Lake | Power BI reading Delta tables directly, with no import refresh. |

## Files and downloads

| File | Used in |
|---|---|
| [Silver_Layer_Queries.sql](https://maktratech.com/project/Silver_Layer_Queries.sql) | Silver |
| [silver_notebooks.zip](https://maktratech.com/project/silver_notebooks.zip) (7 notebooks) | Silver |
| [Gold_Layer_Build.sql](https://maktratech.com/project/Gold_Layer_Build.sql) | Gold 1 |
| [Realtime_KQL_Queries.kql](https://maktratech.com/project/Realtime_KQL_Queries.kql) | Gold 3 |
| [card_auth_simulator.py](https://maktratech.com/project/card_auth_simulator.py) | Gold 3 |

> Tip: Work in order and finish each lesson's check before you move on. If a later step fails, the cause is almost always in an earlier layer.
