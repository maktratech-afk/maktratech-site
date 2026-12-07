---
title: Dataflows Gen2
tag: Fabric
date: 2026-12-07
summary: Clean and load data with the Power Query screen, without writing code.
---

## Before you start

- A workspace and a lakehouse or warehouse.
- Basic Power Query ideas (see "Shaping data with Power Query").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**Dataflow Gen2** is Power Query running in the cloud. You use the same clicks as in Power BI Desktop. At the end you choose a **destination**, such as a lakehouse table. The dataflow then loads the clean data there every time it runs.

## When to use a dataflow

- You like clicks more than code.
- The data is small or medium.
- Business users need to build their own cleaning.

For very big data, or heavy logic, a **notebook** is the better tool.

## Steps: build your first dataflow

1. In your workspace click **+ New item**, then **Dataflow Gen2**.
2. Click **Get data**, pick **Text/CSV** (or SQL Server, Excel, a web page).
3. Pick your file and click **Next**. The Power Query screen opens.
4. Clean the data: use the first row as headers, fix types, remove blank rows.
5. At the bottom right, find **Data destination** and click the small **+** or the gear.
6. Choose **Lakehouse**, pick your lakehouse, type a table name, and choose **Replace** (to reload everything) or **Append** (to add rows).
7. Click **Save settings**, then **Publish**.
8. Wait for the first refresh. Open the lakehouse and look at the new table.

## Run it on a schedule

Click **...** next to the dataflow in the workspace, then **Schedule refresh**. Or add a **Dataflow activity** in a pipeline so it runs as one step.

## Tips

- Turn on **staging** only if you need it. Staging makes a hidden copy and uses more capacity.
- Heavy joins on big data are slow here. Move them to Spark or SQL.
- Dataflows count against your capacity. Watch it on the Monitor page.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Dataflow Gen2 | Power Query that runs in the cloud and can save into a lakehouse or warehouse. |
| Destination | Where the dataflow writes its result. |
| Staging | A hidden copy the dataflow uses to work faster on big data. |

## Check yourself

Try to answer first. Then open the answer.

??? What do you choose at the end of a dataflow?
A data destination, like a lakehouse table.
???

??? When is a notebook better than a dataflow?
For very big data or heavy logic.
???

??? How do you run a dataflow as part of a pipeline?
Add a Dataflow activity.
???
