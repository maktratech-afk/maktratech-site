---
title: Import, DirectQuery and Direct Lake
tag: Power BI
date: 2026-12-07
summary: Three ways a Power BI report gets its data, explained for a first-timer.
---

## Before you start

- You made a first report (see "Your first report").

## The idea in plain words

When you build a report, Power BI must decide **where the data lives while people look at it**. There are three ways.

| Mode | Plain picture |
|---|---|
| **Import** | You photocopy the data into Power BI. Reports are fast. You must re-copy to see new data |
| **DirectQuery** | Power BI phones the source every time someone clicks. Always fresh. Can be slow |
| **Direct Lake** | Power BI reads Delta files in Fabric straight into memory. Fast and fresh. Only for Fabric data |

## Steps: see which mode you used

1. In Power BI Desktop, open **Model view**.
2. Click a table. In **Properties**, look at **Storage mode**. You will see Import, DirectQuery, Dual or Direct Lake.

## Steps: choose a mode when you load data

1. Click **Get data**, pick a SQL database.
2. In the connection window, choose **Import** or **DirectQuery**.
3. Click **OK**.

## A simple rule for beginners

- Start with **Import**. It is simple and fast.
- Choose **DirectQuery** only when you must see changes at once, or the data is too large to copy.
- Choose **Direct Lake** when your data is Delta tables in a Fabric lakehouse or warehouse.

For a deeper guide see the Fabric lesson "Choosing Import, DirectQuery or Direct Lake".

## Words you will hear

| Word | Simple meaning |
|---|---|
| Storage mode | How the model gets its data. |
| Refresh | Copy new data into an Import model. |
| Dual | A table that can act as Import or DirectQuery, as needed. |

## Check yourself

Try to answer first. Then open the answer.

??? Which mode copies the data into Power BI?
Import.
???

??? Which mode needs no refresh and always asks the source?
DirectQuery.
???

??? Which mode is only for Fabric Delta data?
Direct Lake.
???
