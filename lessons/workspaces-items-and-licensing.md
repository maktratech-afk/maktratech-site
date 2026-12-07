---
title: Workspaces, items and licensing
tag: Fabric
date: 2026-12-07
summary: Create a workspace, add items, and understand roles and licences in simple words.
---

![A workspace as a project folder](img/h-workspace.png)

## Before you start

- A Fabric trial or capacity (see "Capacity, SKUs and cost").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **workspace** is a folder in the cloud where a team keeps everything for one project. Inside it you make **items**: lakehouses, notebooks, pipelines, reports.

![A workspace holds items](img/b-workspace.png)

Good habit: **one workspace per project**, or one per stage (dev, test, prod). Do not put every project in one workspace. It gets messy fast.

## Steps: make your first workspace

1. Sign in at **app.fabric.microsoft.com**.
2. In the left menu click **Workspaces**.
3. Click **+ New workspace**.
4. Type a name. Use a clear name, like `bank-project`.
5. Open **Advanced**. Under **License mode**, choose **Trial** (or the Fabric capacity you have).
6. Click **Apply**.

You are now inside an empty workspace.

## Steps: add your first item

1. Inside the workspace click **+ New item**.
2. Search for **Lakehouse** and click it.
3. Give it a name, like `lh_bronze`. Click **Create**.

Done. The lakehouse now shows in the workspace list.

## Who can do what: workspace roles

| Role | What the person can do |
|---|---|
| Admin | Everything, including add or remove people |
| Member | Add people (below Admin), create and edit items |
| Contributor | Create and edit items |
| Viewer | Only look. Cannot change anything |

Start people at **Viewer** or **Contributor**. Give **Admin** to very few people.

## Licences in one minute

- To **build** in Fabric you need a Fabric capacity or trial on the workspace.
- To **read a Power BI report** other people shared, a person may need a **Power BI Pro** licence, unless the workspace is on a large enough Fabric capacity (F64 or bigger).
- Licence rules change. Check the official Microsoft page before you tell a client.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Workspace | A folder for one team or project. |
| Item | A lakehouse, notebook, pipeline, report and so on. |
| Role | What a person is allowed to do in the workspace. |
| Naming | Use prefixes like lh_ (lakehouse), wh_ (warehouse), nb_ (notebook), pl_ (pipeline). |

## Where you use this in the projects

- [Account setup](https://maktratech.com/#/post/proj-01-account-setup) creates the project workspace.

## Check yourself

Try to answer first. Then open the answer.

??? What is a workspace?
A folder in Fabric where a team keeps the items for a project.
???

??? Which role can create items but cannot add people?
Contributor.
???

??? Why use name prefixes like lh_ and nb_?
So you can tell what an item is by its name, even in a long list.
???
