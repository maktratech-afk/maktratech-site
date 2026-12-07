---
title: Shortcuts
tag: Fabric
date: 2026-12-07
summary: Use data that lives somewhere else, without copying it.
---

## Before you start

- A lakehouse (see "Workspaces, items and licensing").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **shortcut** is like a shortcut on your desktop. It looks like a folder in your lakehouse, but it points to data that lives somewhere else. Nothing is copied. When you open the shortcut, you read the real data.

![Shortcuts point to other places](img/b-shortcut.png)

You can point to:

- another lakehouse or warehouse in Fabric,
- Azure Data Lake Storage Gen2,
- Amazon S3,
- Google Cloud Storage,
- and a few more sources that Microsoft keeps adding.

## Why use shortcuts

- **No copy, no extra storage bill** for the same data.
- **Always fresh.** You see the newest files at once.
- **Share between teams.** The Sales team can use a Finance table without asking for a copy.

## Steps: add a shortcut

1. Open your lakehouse.
2. In the **Tables** or **Files** area, click the **...** menu and choose **New shortcut**.
3. Pick the source, for example **Azure Data Lake Storage Gen2** or **Microsoft OneLake**.
4. For an outside source, make a **connection** (a saved login) and enter the folder path. For OneLake, just pick the item and the table.
5. Click **Create**.
6. The shortcut appears with a small link icon. Click it and look at the data.

## Good to know

- A shortcut in **Tables** should point to a Delta table folder. Then Spark and SQL can see it as a table.
- **Deleting a shortcut does not delete the real data.** Deleting a file inside the target through the shortcut can, so be careful.
- Reads use the **permissions** of the connection or the user. If someone cannot see the data, ask who owns the source.
- Reading through a shortcut from S3 or GCS can cost network fees on the other cloud. Ask before you build big dashboards on it.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Shortcut | A pointer to data stored somewhere else. |
| Connection | A saved login to an outside data source. |
| Target | The real place the shortcut points to. |

## Where you use this in the projects

- [Bronze files](https://maktratech.com/#/post/proj-06-bronze-files) reads source files from storage.
- [Azure ADLS design](https://maktratech.com/#/post/az-02-storage-fundamentals) shows the storage you can point a shortcut to.

## Check yourself

Try to answer first. Then open the answer.

??? Does a shortcut copy the data?
No. It points to the original data.
???

??? If you delete a shortcut, is the real data deleted?
No. Only the pointer goes away.
???

??? Name two places a shortcut can point to.
Another lakehouse, ADLS Gen2, Amazon S3 or Google Cloud Storage.
???
