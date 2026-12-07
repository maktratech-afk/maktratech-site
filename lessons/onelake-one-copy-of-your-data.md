---
title: OneLake: one copy of your data
tag: Fabric
date: 2026-12-07
summary: OneLake is the single storage place behind Fabric. Learn what it is and what a shortcut does.
---

![OneLake as one shared lake](img/h-onelake.png)

## Before you start

- You read "What Microsoft Fabric is".

## The idea in plain words

Think of **OneDrive**. You put a file in one place, and all your apps can open it. **OneLake is OneDrive for data.** Every Fabric tool saves its data in OneLake, and every Fabric tool can read it.

![OneLake in one picture](img/b-onelake.png)

You never have to create OneLake. Every Fabric account already has one. There is one OneLake for the whole company.

## Why one copy matters

Without OneLake, each team makes its own copy of the same data. The numbers drift. Someone updates one copy and forgets the other. Then two reports show two different answers.

With OneLake, the warehouse, the notebook and Power BI all look at **the same files**. When the data changes, everyone sees the change.

## What is stored inside

- Tables are saved in the **Delta** format. (See the lesson on Delta tables.)
- Under the hood, a Delta table is a folder of **Parquet** files. Parquet is a file type made for data. It is small and fast.
- You can also store plain files, like CSV, JSON or pictures, in a folder called **Files**.

## Shortcuts: use data without copying it

Sometimes the data already lives somewhere else, for example in Amazon S3 or Azure storage. A **shortcut** is like a pointer. It makes the data look like it is inside your lakehouse, but nothing is copied.

Steps to make one:

1. Open your lakehouse.
2. Next to **Files** or **Tables**, click the three dots **...**
3. Choose **New shortcut**.
4. Pick the place the data lives (for example **Amazon S3** or **Azure Data Lake Storage Gen2**).
5. Sign in, choose the folder, click **Create**.

The folder now appears in your lakehouse with a small link icon.

> Tip: A shortcut is good for reading. If you delete the shortcut, the original data stays safe.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Delta | The table format used in OneLake. It keeps a history of changes. |
| Parquet | The file type that stores the real data in small, fast columns. |
| Shortcut | A pointer to data in another place. No copy is made. |
| Files / Tables | The two areas of a lakehouse: raw files, and Delta tables. |

## Where you use this in the projects

- [Bronze files](https://maktratech.com/#/post/proj-06-bronze-files) puts raw bank files into the Files area.
- The gold tables and the semantic model all read from OneLake.

## Check yourself

Try to answer first. Then open the answer.

??? Why is one copy of data a good idea?
Everyone sees the same numbers. No private copies drift apart.
???

??? What is a shortcut?
A pointer that makes data in another place look like it is inside your lakehouse. Nothing is copied.
???

??? What format are Fabric tables stored in?
Delta, which is made of Parquet files plus a log of changes.
???
