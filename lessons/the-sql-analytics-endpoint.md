---
title: The SQL analytics endpoint
tag: Fabric
date: 2026-12-07
summary: The read-only SQL door of a lakehouse, and how it differs from a warehouse.
---

## Before you start

- A lakehouse with a Delta table.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

When you make a lakehouse, Fabric also makes a **SQL analytics endpoint** for it. It lets SQL people (and Power BI) read the Delta tables of the lakehouse with T-SQL. You do not set it up. It is there.

## What you can and cannot do

| You can | You cannot |
|---|---|
| `SELECT` from lakehouse tables | `INSERT`, `UPDATE`, `DELETE` on those tables |
| Make **views** | Create tables with data |
| Add SQL security (grant, deny, row-level security) | Write to the lakehouse with SQL |
| Connect SSMS, Azure Data Studio, Power BI | |

To change data in the lakehouse, use **Spark**. If your team needs full SQL write, use a **warehouse**.

## Steps: open and query it

1. Open your lakehouse.
2. At the top right, switch the drop-down from **Lakehouse** to **SQL analytics endpoint**.
3. Click **New SQL query**.
4. Run:

```sql
SELECT TOP 10 * FROM dbo.customers_demo;
```

## Steps: connect from outside

1. In the workspace, find the SQL analytics endpoint item (or its settings).
2. Click **...**, then **Copy SQL connection string**.
3. In SSMS or Azure Data Studio, paste it as the server name and sign in with Microsoft Entra.

## The sync delay

The endpoint finds new tables and changes in the background. This usually takes a short time, but sometimes there is a **delay**. If a new table does not show yet:

1. Click **Refresh** in the explorer.
2. Use the **Refresh metadata** option on the endpoint (also available through an API for pipelines).
3. Wait a minute and try again.

## Good to know

- Views you make here are stored in the endpoint, not in the lakehouse files.
- A shortcut table also shows up, if it points to a Delta table.
- Heavy read queries use capacity, just like other work.

## Words you will hear

| Word | Simple meaning |
|---|---|
| SQL analytics endpoint | A read-only T-SQL door to lakehouse tables. |
| View | A saved query that looks like a table. |
| Metadata sync | The background step that makes new tables visible in the endpoint. |

## Check yourself

Try to answer first. Then open the answer.

??? Can you UPDATE a lakehouse table through the SQL endpoint?
No. It is read only. Use Spark or a warehouse.
???

??? A new table does not show up. What do you try?
Refresh, or run a metadata refresh, then wait a minute.
???

??? Where do you copy the connection string for SSMS?
From the SQL analytics endpoint item, using Copy SQL connection string.
???
