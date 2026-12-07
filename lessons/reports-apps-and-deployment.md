---
title: Reports, apps and deployment
tag: Fabric
date: 2026-12-07
summary: Share your work the right way: the report, an app, or a link.
---

## Before you start

- A published report in a workspace.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

You have built a report. Now people have to see it. There are three ways to share. Pick the one that fits.

| Way | What it is | Good for |
|---|---|---|
| **Share link** | You send a link to a person or group | One report, a few people |
| **Workspace access** | You add people to the workspace as Viewer | Your own team |
| **App** | A clean bundle of reports and dashboards for readers | Many readers, a polished experience |

## Steps: share one report by link

1. Open the report in the service.
2. Click **Share** at the top.
3. Type the names or email addresses. Choose the link type (people in your organisation, or specific people).
4. Decide whether they can **share** or **build** on the model.
5. Click **Send**.

## Steps: publish an app

1. Open the workspace.
2. Click **Create app** (or **Update app** the next time).
3. On **Setup**, give it a name, a description and a theme colour.
4. On **Content**, pick which reports to include and put them in a good order.
5. On **Audience**, add people or groups. You can make several audiences with different content.
6. Click **Publish app**.

Readers see only the app. They do not see your messy work in the workspace. You can keep editing the workspace and click **Update app** when you are ready.

## A safe way to release changes

1. Build in a **dev** workspace.
2. Move to **test** with a **deployment pipeline** (see "Deployment pipelines").
3. Check it. Then deploy to **prod** and update the app.

## Good habits

- Do not give readers the **Viewer** role on a messy dev workspace. Use an app or a prod workspace.
- Use **groups**, not single names, so you do not have to update lists.
- Check the **licence** of readers. Some need Power BI Pro, unless your capacity is big enough to let free users read.

## Words you will hear

| Word | Simple meaning |
|---|---|
| App | A packaged set of reports for readers. |
| Audience | A group of people who see certain app content. |
| Viewer | A role that can read but not change. |

## Where you use this in the projects

- [Power BI build](https://maktratech.com/#/post/proj-12-powerbi-build) makes the bank report.

## Check yourself

Try to answer first. Then open the answer.

??? When do you use an app instead of a link?
When many readers need a clean, organised set of reports.
???

??? Why use groups for audiences?
So you do not need to edit a name list every time people change.
???

??? What do readers of an app not see?
The workspace and your work in progress.
???
