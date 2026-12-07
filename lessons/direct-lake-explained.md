---
title: Direct Lake explained
tag: Fabric
date: 2026-12-07
summary: The newest storage mode: Power BI reads OneLake files directly. Fast, and always fresh.
---

![Direct Lake](img/h-direct-lake.png)

## Before you start

- You know what a semantic model is (see "Semantic models in Fabric").
- Gold tables saved as Delta tables in a lakehouse or warehouse.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**Import** copies your data into the model. It is fast but you must refresh it. **DirectQuery** asks the source every time. It is fresh but can be slow. **Direct Lake** is the third way: the model reads the **Delta files in OneLake** straight into memory when needed. It is fast **and** fresh, with no big copy to refresh.

![Direct Lake](img/b-directlake.png)

## How it works, simply

1. Your Delta tables live in OneLake as Parquet files.
2. When a report needs a column, the model loads **only that column** into memory.
3. When new data arrives in the table, the model needs to look at the latest files. This is called **reframing**. It takes seconds, because it only reads the table notes, not all the data.

## Steps: make a Direct Lake model

1. Open your **lakehouse**.
2. At the top click **New semantic model**.
3. Name it, tick the tables you want, and click **Confirm**.
4. Open the model. Click **Open data model** and add relationships and measures.
5. Click **New report** to build a report on it.

## Keep the model fresh

- By default, the model can follow the lakehouse tables automatically (check the setting called **Keep your Direct Lake data up to date**).
- Or, at the end of your load pipeline, add a **Semantic model refresh** activity. It reframes the model after the data is ready. This is the safest way.

## What makes Direct Lake work best

| Do this | Why |
|---|---|
| Use **star schema** Gold tables | Simple and fast, like all Power BI models |
| Run **OPTIMIZE** and use **V-Order** | Fewer, better laid-out files load faster |
| Keep tables **narrow** (few columns) | Less memory to load |
| Avoid thousands of tiny files | Reads become slow |

## A word on fallback

Some Direct Lake models can **fall back to DirectQuery** when they hit a limit, for example data too big for the capacity size, or a feature that is not supported. The report still works, but slower. Newer Direct Lake on OneLake models have different rules and do not fall back in the same way. Read the current Microsoft Learn page "Direct Lake overview" for the up-to-date limits for your capacity.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Direct Lake | A mode where the model reads Delta files in OneLake. |
| Reframing | The model looks at the newest files. Fast. |
| Fallback | Switching to DirectQuery when Direct Lake cannot be used. |
| Framing | The set of files the model sees at one moment. |

## Where you use this in the projects

- [Gold model and report](https://maktratech.com/#/post/proj-11-gold-model-report) builds the bank model.

## Check yourself

Try to answer first. Then open the answer.

??? What is reframing?
The model updates which files it sees, so it shows the newest data. It is fast because no data is copied.
???

??? Why run OPTIMIZE for Direct Lake?
Fewer, bigger, well laid-out files load faster into memory.
???

??? What can happen when Direct Lake hits a limit?
It may fall back to DirectQuery and become slower.
???
