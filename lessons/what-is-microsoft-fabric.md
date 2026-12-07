---
title: What Microsoft Fabric is
tag: Fabric
date: 2026-12-07
summary: Fabric explained in simple words: one place for data work, with one storage called OneLake.
---

![Several separate data tools merging into one connected platform](img/h-what-is-fabric.png)

## Before you start

- Nothing. This is the first lesson.
- You do not need to know any cloud tools.

## The idea in plain words

Before Fabric, a data team used many separate tools. One tool to move data. One to clean it. One to store it. One to make reports. Each tool had its own login, its own bill and its own copy of the data.

**Microsoft Fabric puts all of these in one place.** You log in once, in one website. All the tools share one storage place called **OneLake**. And you pay for one thing, called a **capacity**.

![Fabric in one picture](img/b-fabric-stack.png)

Read the picture from top to bottom:

1. **Experiences** are the tools. Power BI for reports. Data Factory to move data. Data Engineering for notebooks with Spark. Data Warehouse for SQL. Real-Time for live data.
2. **Items** are the things you make with those tools. A lakehouse, a notebook, a pipeline, a report.
3. **Workspace** is the folder where a team keeps its items.
4. **OneLake** is where the data really lives.
5. **Capacity** is the computer power. This is what you pay for.

## Why people use it

- **One login, one website.** No jumping between five products.
- **One copy of data.** The warehouse, the notebook and Power BI all read the same files.
- **Easy to start.** There is a free 60-day trial, so you can learn without paying.

## What you can do with Fabric

| I want to... | I use... |
|---|---|
| Store raw files and tables | Lakehouse |
| Run SQL on clean tables | Warehouse |
| Move data from a database or file | Data pipeline |
| Clean data with code | Notebook (Spark, Python) |
| Show numbers to managers | Power BI report |
| Catch live events | Eventstream |

## Try it yourself

1. Open your web browser and go to **app.fabric.microsoft.com**.
2. Sign in with your work or school email. (Personal Gmail or Outlook emails do not work for Fabric. The project lesson on account setup shows how to get a free trial account.)
3. Look at the left side. You should see **Home**, **Workspaces** and other menu items.
4. Click **Workspaces**. This is where your work will live.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Tenant | Your company or school account in Microsoft. Everything sits inside it. |
| OneLake | The one storage place for all Fabric data. |
| Capacity | The computer power you pay for. |
| Workspace | A folder for a team and its items. |
| Item | Anything you create: lakehouse, notebook, report. |

## Where you use this in the projects

- The first project lesson, [account setup](https://maktratech.com/#/post/proj-01-account-setup), creates your free Fabric trial.
- [Fabric overview](https://maktratech.com/#/post/proj-02-fabric-overview) uses the same ideas on the bank project.

## Check yourself

Try to answer first. Then open the answer.

??? What is the one big idea of Fabric?
Many data tools in one product, using one storage place (OneLake) and one bill (capacity).
???

??? Where does the data really live?
In OneLake. Every tool in Fabric reads and writes there.
???

??? What do you pay for?
The capacity: the computer power that runs your work.
???
