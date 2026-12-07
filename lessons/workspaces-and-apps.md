---
title: Workspaces and apps
tag: Power BI
date: 2026-12-07
summary: Where your Power BI work lives, and how to give readers a clean app.
---

## Before you start

- A Power BI account and a published report.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

In the Power BI service, a **workspace** is where a team builds: reports, semantic models, dashboards. An **app** is the tidy version you give to readers. Builders work in the workspace. Readers use the app.

It is the same workspace idea as in Fabric. They are the same place.

## Steps: set up a good workspace

1. Go to **app.powerbi.com**, click **Workspaces**, then **New workspace**.
2. Name it, for example `Bank - Reporting`.
3. In **Advanced**, choose the licence mode (Pro, Premium per user, or Fabric capacity).
4. Click **Apply**.
5. Open **Manage access** and add your **team** as Contributor or Member. Use groups.

## Steps: publish an app for readers

1. In the workspace, click **Create app**.
2. **Setup:** give a name and a short description.
3. **Content:** add the reports and set the order of pages and reports. Hide ones that are not ready.
4. **Audience:** add a security group of readers. Make more audiences if people should see different reports.
5. Click **Publish app**. Copy the link and send it.

When you change reports, click **Update app** to push the changes. Readers see no changes until you do.

## A simple structure

| Workspace | Use |
|---|---|
| `Bank - Dev` | Build and break things |
| `Bank - Test` | Check before release |
| `Bank - Prod` | The real thing. App is made from here |

Use a **deployment pipeline** to move between them.

## Good habits

- Do not give readers a **role** in the workspace. Use an **app**.
- Give every report a **description** and an **owner**.
- Put reports and models in **different workspaces** when many reports use one model (a "shared model" workspace).
- Remove old reports every quarter.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Workspace | A shared place to build Power BI content. |
| App | A packaged set of reports for readers. |
| Audience | Who sees which part of an app. |

## Check yourself

Try to answer first. Then open the answer.

??? Who works in a workspace and who uses an app?
Builders work in the workspace. Readers use the app.
???

??? What do readers need to see changes after you edit?
You must click Update app.
???

??? Why avoid giving readers a workspace role?
They would see work in progress, and some roles allow editing.
???
