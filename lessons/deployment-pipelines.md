---
title: Deployment pipelines
tag: Fabric
date: 2026-12-07
summary: Move your work from dev to test to prod safely, with one click and a comparison.
---

![Dev, test, prod](img/h-deployment.png)

## Before you start

- Three workspaces, for example `bank-dev`, `bank-test`, `bank-prod`.
- Admin rights on the workspaces.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Never edit things that people use. Build in **dev**, check in **test**, then **deploy** to **prod**. A **deployment pipeline** is the Fabric and Power BI tool that copies items from one stage to the next, and shows what is different.

![Dev, test, prod](img/b-deploy.png)

(This lesson serves both the Fabric and the Power BI track.)

## Steps: make a pipeline

1. In the left menu click **Workspaces**, then **Deployment pipelines**.
2. Click **Create pipeline**. Name it `bank_release`.
3. Keep the default of 3 stages: **Development, Test, Production** (you can rename or add stages).
4. Click **Create**.

## Steps: attach workspaces

1. In each stage, click **Assign a workspace**.
2. Pick the dev workspace for Development, the test workspace for Test, the prod workspace for Production.
3. Click **Assign**.

## Steps: deploy

1. In the **Development** stage, you will see the list of items.
2. Tick the items to move (or choose **Select all**).
3. Click **Deploy to test**.
4. Check the Test stage. Items now show a green **same as source** status, or an orange **different** status if something changed.
5. Test your work. When it is good, click **Deploy to production**.

## Deployment rules

Test and prod usually use **different data sources**. A **deployment rule** changes a setting on the way: for example, the server name of the database, or a parameter value.

1. In the target stage click the **lightning bolt** (Deployment rules) next to an item.
2. Choose the setting type (data source or parameter).
3. Set the value for this stage.
4. Click **Save**.

(Fabric also has **Variable libraries** for the same job. See the lesson on them.)

## Good habits

- **Compare** before you deploy. It shows exactly what will change.
- Deploy **small and often**. Large releases hide bugs.
- Never fix things directly in prod. Fix in dev and deploy.
- Give the pipeline a clear **owner** and a note of what each release contains.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Stage | One step in the pipeline: dev, test or prod. |
| Deploy | Copy items to the next stage. |
| Deployment rule | A setting that changes per stage. |
| Compare | See what differs between two stages. |

## Check yourself

Try to answer first. Then open the answer.

??? What does a deployment pipeline do?
It copies items from one stage to the next and shows differences.
???

??? Why use deployment rules?
Test and prod use different data sources or settings, and rules change them on the way.
???

??? Where should you fix a bug found in prod?
In dev. Then deploy forward.
???
