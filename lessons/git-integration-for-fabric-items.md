---
title: Git integration for Fabric items
tag: Fabric
date: 2026-12-07
summary: Save your workspace in Git, so you have history, branches and reviews.
---

## Before you start

- A Git repository in Azure DevOps or GitHub.
- Admin or Member rights on the workspace.
- A tenant setting that allows Git integration (ask your admin if the option is missing).

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Without Git, a changed notebook has no history. With Git, every change is saved with a time and a name, and you can go back. In Fabric, you connect a **workspace** to a **branch** of a repository. Fabric turns supported items (notebooks, pipelines, semantic models, reports and more) into files in a folder.

## Steps: connect a workspace

1. Open the workspace. Click **Workspace settings**, then **Git integration**.
2. Choose the **Git provider**: Azure DevOps or GitHub.
3. Sign in and pick the **organisation, project (or owner), repository and branch**. Type a **folder name**, for example `/fabric`.
4. Click **Connect and sync**.

## Steps: save your work (commit)

1. Change something, for example edit a notebook.
2. At the top you see a **Source control** icon with a number. Click it.
3. Under **Changes**, tick the items. Type a short message, like `Fix silver customer clean`.
4. Click **Commit**.

## Steps: get others' work (update)

1. Open **Source control**.
2. If it says **Updates**, click **Update all**.

## A simple team plan

| Branch | Workspace |
|---|---|
| `dev` | Dev workspace (everyone commits here, after review) |
| `main` | Test or prod workspace (deploy from here) |
| `feature/xyz` | A personal workspace, one per big change |

Steps for a change:
1. Make a **branch** from `dev`, using **Branch out to new workspace** if you want your own workspace.
2. Do the work. Commit.
3. Open a **pull request** in Azure DevOps or GitHub. A teammate reviews.
4. Merge to `dev`. Then **Update** the dev workspace.

## Good to know

- **Not every item type is supported.** Check the current list on Microsoft Learn.
- Git stores the **definition** (the code and settings), not the **data**.
- Do not edit the same item in two branches at once. You will get a conflict.
- Secrets do not belong in Git. Use Key Vault.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Commit | Save a set of changes with a message. |
| Branch | A separate line of work. |
| Pull request | A request to merge your branch after review. |
| Sync | Make the workspace and the Git branch match. |

## Check yourself

Try to answer first. Then open the answer.

??? What does Git store for Fabric items?
The definition (code and settings), not the data.
???

??? How do you save your changes to Git from Fabric?
Open Source control, tick the items, write a message and click Commit.
???

??? Why use branches?
So people work on changes separately and merge them after review.
???
