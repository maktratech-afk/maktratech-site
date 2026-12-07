---
title: Parameters and incremental refresh
tag: Power BI
date: 2026-12-07
summary: Refresh only the new data of a big table, using RangeStart and RangeEnd.
---

## Before you start

- A big table with a date or datetime column, from a source that folds (see "Query folding").
- Power BI Desktop and a workspace to publish to.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

If a table has 100 million rows from 5 years, you do not reload it all every night. **Incremental refresh** keeps old data fixed and reloads **only the last few days**.

## Steps: set it up

**1. Make two parameters**

1. In Power Query click **Manage parameters**, then **New parameter**.
2. Name: `RangeStart`. Type: **Date/Time**. Current value: `1/1/2024 12:00:00 AM`.
3. Make another: `RangeEnd`. Type: **Date/Time**. Current value: `1/2/2024 12:00:00 AM`.

The names must be exactly `RangeStart` and `RangeEnd`.

**2. Filter the table with them**

1. Click the date column filter arrow, then **Date/Time Filters**, **Custom Filter**.
2. First line: **is after or equal to** `RangeStart`.
3. Second line: **is before** `RangeEnd`.
4. Click **OK**. (Use "before" for the end. This avoids loading the same row in two partitions.)
5. Check that **View Native Query** is still clickable (folding).

**3. Set the policy**

1. Close and apply. In the Data pane, right-click the table, then **Incremental refresh**.
2. Turn it on.
3. **Archive data starting:** `5 years` before the refresh date.
4. **Incrementally refresh data starting:** `7 days` before the refresh date.
5. Optionally tick **Detect data changes** and choose a `last_modified` column, so only changed days reload.
6. Click **Apply**.

**4. Publish**

1. Publish to the workspace.
2. Set the **credentials** for the source in the dataset settings and run the first refresh. The first refresh is **slow**, because it builds all the partitions. Later refreshes are quick.

## Other uses of parameters

- A **server** or **database** parameter lets you switch from test to prod.
- A **folder path** parameter lets you move to a new folder.

## Good to know

- Without folding, incremental refresh will still work, but it will read everything each time, so it will not help.
- If you use **Direct Lake**, you do not need incremental refresh in the model. You manage the load in Delta tables.

## Words you will hear

| Word | Simple meaning |
|---|---|
| RangeStart / RangeEnd | Two special parameters Power BI fills in for each partition. |
| Partition | A slice of a table, such as one month. |
| Archive | Old data that is not refreshed. |

## Check yourself

Try to answer first. Then open the answer.

??? What two parameters does incremental refresh need?
RangeStart and RangeEnd, both Date/Time.
???

??? Why is the first refresh slow?
It builds all the old partitions.
???

??? What must still fold for incremental refresh to help?
The filter on the date column.
???
