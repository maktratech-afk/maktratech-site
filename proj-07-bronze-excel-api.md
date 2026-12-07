---
title: Bronze 3: Excel with Dataflow Gen2, REST API, master pipeline and schedule
tag: Project
date: 2026-12-07
summary: Reshape Excel targets with a dataflow, call a REST API, then run all Bronze loads from one scheduled pipeline.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Bronze 2 done: the file sources are in `lh_bronze`
- The two Excel workbooks from `04_branch_targets` in your package
- Internet access, because the exchange-rate API is public and called from Fabric
- Your laptop awake and the gateway running at the scheduled time (the master pipeline includes the PostgreSQL load)

## Part 6: Branch targets from Excel (S04)

Finance sends one Excel workbook per financial year. The sheet is built for people to read: a title on top, one column per month, and a note at the bottom. A Copy activity cannot help here, because it does not read .xlsx and cannot reshape. A Dataflow Gen2 opens the workbook, removes the extra rows, and unpivots the months into rows.

| Item | Value |
|---|---|
| Files | `branch_targets_FY2025_26.xlsx and branch_targets_FY2026_27.xlsx, sheet Targets` |
| Layout | Rows 1 to 3 are a title, a description and a blank row. Row 4 is the header. Rows 5 to 154 are data. Row 155 is blank and row 156 is a note. |
| Columns | Region, Branch Code, Branch Name, Metric, Apr to Mar (12 months), FY Total |
| Metrics | Deposits (INR Lakh), Loan Disbursement (INR Lakh), New Accounts (Count) |
| Result | 50 branches x 3 metrics x 12 months = 1,800 rows per file, 3,600 in total |

Copy data moves data as it is and handles DelimitedText, JSON, Parquet, Avro and Binary. Dataflow Gen2 uses Power Query, so it can open Excel, drop rows, unpivot and change types. This is the only Bronze source that needs it.

- FY Total holds formulas with no stored values in these files, so the dataflow drops the column. Silver can recalculate totals.

### Step 25: Upload the workbooks

1. In lh_bronze, select landing > **...** > **New subfolder**. Name: targets.
2. Upload both workbooks from 04_branch_targets into that folder.
3. **Note the real path.** In the lab build they landed at landing/targets/04_branch_targets. Expand the folders in the Explorer and note the exact path, because the dataflow code needs it.

### Step 26: Create the dataflow and connect to the lakehouse

1. In ws-bank-dev, select **New item** > **Dataflow Gen2**. Name: df_branch_targets. Move it into 02_ingestion.
2. Select **Get data** > **More**. Search for **Lakehouse**, select the Lakehouse connector, then **Connect**. Sign in if asked.
3. In the **Navigator**, expand ws-bank-dev > lh_bronze > **Files** > landing > targets, and drill down to the folder holding the two workbooks.
4. Tick **one workbook** and select **Create**. This gives you a working query with the correct workspace and lakehouse IDs, which the next step builds on.
5. Select **Home** > **Advanced editor** and copy the code you see into a text file. It contains your own IDs, which look like this:

```text
let
  Source = Lakehouse.Contents(null),
  Navigation = Source{[workspaceId = "<your workspace id>"]}[Data],
  #"Navigation 1" = Navigation{[lakehouseId = "<your lakehouse id>"]}[Data],
  #"Navigation 2" = #"Navigation 1"{[Id = "Files", ItemKind = "Folder"]}[Data],
  ...
in
  ...
```

A community report says Dataflow Gen2 cannot open Excel files from a OneLake URL. The Lakehouse connector works, because it hands the file over as binary content rather than as a URL.

### Step 27: Reshape both workbooks in one query

1. Still in the **Advanced editor**, delete everything and paste the code below.
2. Replace the two IDs with your own from Step 26, and check the four folder names match your real path.

```text
let
  Source = Lakehouse.Contents(null),
  Navigation = Source{[workspaceId = "<your workspace id>"]}[Data],
  Lake = Navigation{[lakehouseId = "<your lakehouse id>"]}[Data],
  FilesRoot = Lake{[Id = "Files", ItemKind = "Folder"]}[Data],
  Landing = FilesRoot{[Name = "landing"]}[Content],
  Targets = Landing{[Name = "targets"]}[Content],
  Folder = Targets{[Name = "04_branch_targets"]}[Content],
  Books = Table.SelectRows(Folder, each Text.EndsWith([Name], ".xlsx")),
  WithSheet = Table.AddColumn(Books, "Sheet", each
    Table.PromoteHeaders(
      Table.Skip(Excel.Workbook([Content], null, true){[Item = "Targets", Kind = "Sheet"]}[Data], 3),
      [PromoteAllScalars = true])),
  KeepCols = Table.SelectColumns(WithSheet, {"Name", "Sheet"}),
  Expanded = Table.ExpandTableColumn(KeepCols, "Sheet",
    {"Region", "Branch Code", "Branch Name", "Metric", "Apr", "May", "Jun", "Jul",
     "Aug", "Sep", "Oct", "Nov", "Dec", "Jan", "Feb", "Mar"}),
  Rows = Table.SelectRows(Expanded, each [Branch Code] <> null),
  Unpivoted = Table.UnpivotOtherColumns(Rows,
    {"Name", "Region", "Branch Code", "Branch Name", "Metric"}, "month", "target_value"),
  Renamed = Table.RenameColumns(Unpivoted,
    {{"Name", "source_file"}, {"Region", "region"}, {"Branch Code", "branch_code"},
     {"Branch Name", "branch_name"}, {"Metric", "metric"}}),
  WithYear = Table.AddColumn(Renamed, "fiscal_year",
    each Text.BetweenDelimiters([source_file], "branch_targets_", ".xlsx"), type text),
  WithMeta = Table.AddColumn(WithYear, "_ingested_at",
    each DateTime.From(DateTimeZone.UtcNow()), type datetime),
  Typed = Table.TransformColumnTypes(WithMeta,
    {{"target_value", type number}, {"region", type text}, {"branch_code", type text},
     {"branch_name", type text}, {"metric", type text}, {"month", type text},
     {"source_file", type text}})
in
  Typed
```

3. Select **OK** and check the preview.

| What each step does |  |
|---|---|
| `Folder` | stops at the folder, so both workbooks are in scope |
| `Books` | keeps only the .xlsx files |
| `WithSheet` | opens each workbook, takes the Targets sheet, skips 3 title rows, promotes row 4 to headers |
| `Rows` | drops the blank row and the note by removing rows with no branch code |
| `Unpivoted` | turns the 12 month columns into 12 rows, giving month and target_value |
| `WithYear` | reads FY2025_26 out of the file name |
| `Typed` | sets the data types |

4. The preview shows the columns source_file, region, branch_code, branch_name, metric, month, target_value, fiscal_year, _ingested_at, and **3,600 rows**. If it shows 1,800, only one workbook was picked up, so check the folder name.

The Lakehouse connector gives the folder a Name column and a Content column. The Blob connector names these differently, so code written for Blob fails here with "The column 'Name' of the table wasn't found".

### Step 28: Set the destination and publish

1. At the bottom right, select **+** next to **Data destination**, then **Lakehouse**. Sign in if asked and select **Next**.
2. Choose workspace ws-bank-dev, lakehouse lh_bronze, and a **New table** named branch_targets. Select **Next**.
3. Untick **Use automatic settings**. Set the update method to **Replace**. Leave the column mapping as shown. Select **Save settings**.
4. Select **Publish** at the top right and wait for the first refresh to finish.
5. In the lh_bronze SQL analytics endpoint, run:

```sql
SELECT fiscal_year, COUNT(*) AS rows_loaded,
COUNT(DISTINCT branch_code) AS branches,
COUNT(DISTINCT metric) AS metrics
FROM dbo.branch_targets
GROUP BY fiscal_year
ORDER BY fiscal_year;

SELECT TOP 6 region, branch_code, branch_name, metric, month, target_value
FROM dbo.branch_targets
WHERE branch_code = 'BR034' AND fiscal_year = 'FY2025_26';
```

6. Two rows, one per file, each with 1,800 rows, 50 branches and 3 metrics. The sample rows show Bhopal Main Branch in the Central region, with Deposits for Apr at 241.4.

This table uses Replace, not Append, because the dataflow reads every workbook in the folder on each run. The workbooks are the history, so Replace keeps one copy of each target. Finance issues revisions as a new file, which the next refresh picks up.

If setting the destination fails with **InvalidQueriesMetadata**, select the last step in **Applied steps** and wait for the preview to load, delete any other queries in the left pane, rename the query to branch_targets, then save, reopen the dataflow and try again.

## Part 7: Exchange rates from a REST API (S07)

The Frankfurter API publishes European Central Bank reference rates. It needs no key and no sign-up. This source matters because the transactions table carries original_currency and original_amount for foreign card payments, and Gold needs the rate for the day of the transaction to report everything in rupees.

| Item | Value |
|---|---|
| Base URL | `https://api.frankfurter.dev` |
| Latest rates | `v1/latest?base=INR&symbols=USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF` |
| History | `v1/2024-11-01..2026-10-30?base=INR&symbols=USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF` |
| Bronze tables | `fx_rates_raw (one row per daily call) and fx_rates_history_raw (one row, loaded once)` |

### Step 29: Test the API

1. Paste this into a browser:

```text
https://api.frankfurter.dev/v1/latest?base=INR&symbols=USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF
```

2. The response is JSON with amount, base, date, and a nested rates object holding the ten currencies.

### Step 30: Build the daily copy

1. In ws-bank-dev, select **New item** > **Data pipeline**. Name: pl_ingest_fx_rates. Move it into 02_ingestion.
2. Add a **Copy data** activity named cp_fx_latest. On the **Source** tab, set Data store type to **External**, then **New** connection:

| Field | Value |
|---|---|
| Connection type | REST |
| Base URL | `https://api.frankfurter.dev` |
| Connection name | `conn_rest_frankfurter` |
| Authentication kind | Anonymous |

3. Still on the **Source** tab, set Request method to **GET** and Relative URL to:

```text
v1/latest?base=INR&symbols=USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF
```

4. Under **Advanced** > **Additional columns**, add _ingested_at = @utcnow() and _pipeline_run_id = @pipeline().RunId.
5. On the **Destination** tab: Connection lh_bronze, Root folder **Tables**, Schema dbo, Table name fx_rates_raw, Table action **Append**.
6. On the **Mapping** tab, select **Import schemas**. The import flattens rates into ten columns named rates.AUD, rates.CAD and so on, alongside amount, base and date. Keep that: one column per currency is easier to query than JSON text.
7. Select **Save**, then **Run**. Check the result:

```sql
SELECT amount, base, date, [rates.USD], [rates.EUR], [rates.SGD], [_ingested_at]
FROM dbo.fx_rates_raw;
```

8. One row is returned, with base INR and rates.USD around 0.0108.

Column names containing a dot need square brackets in T-SQL, as in [rates.USD]. To get one JSON column instead of ten, expand **Column flatten settings**, turn on **Treat struct as string**, and import the schema again.

### Step 31: Add the history copy, then switch it off

1. Add a second **Copy data** activity named cp_fx_history, with **no arrow** between the two, so they run side by side.
2. **Source** tab: Data store type **External**, Connection conn_rest_frankfurter, Request method **GET**, and Relative URL:

```text
v1/2024-11-01..2026-10-30?base=INR&symbols=USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF
```

3. Add the same two additional columns as before.
4. **Destination** tab: Connection lh_bronze, Root folder **Tables**, Schema dbo, Table name fx_rates_history_raw, Table action **Append**.
5. **Mapping** tab: select **Import schemas**. This response holds one entry per date, so the import can produce hundreds of columns. If it does, expand **Column flatten settings**, turn on **Treat struct as string**, and import again, so rates lands as a single text column.
6. Select **Save**, then **Run** once. Check the result:

```sql
SELECT amount, base, start_date, end_date, LEN(rates) AS rates_length
FROM dbo.fx_rates_history_raw;
```

7. One row is returned, starting 2024-11-01, with a large rates_length because it holds about two years of daily rates as text.
8. Select cp_fx_history > **General** tab and set **Activity state** to **Deactivated**. If a **Mark activity as** option appears, choose **Succeeded**. Select **Save**.

Deactivated means the activity is skipped when the pipeline runs, while keeping all its settings on the canvas. Without it, every daily run would append the whole history again: after 30 days there would be 30 identical history rows. The daily run then calls only cp_fx_latest.

## Part 8: Daily orchestration and final check

A master pipeline runs the batch ingestion pipelines, so one schedule starts the whole Bronze load. The four pipelines are independent, so they run side by side with no arrows between them.

![pl_master_daily calls the four ingestion pipelines](img/bz-4.png)

### Step 32: Build pl_master_daily

1. In ws-bank-dev, select **New item** > **Data pipeline**. Name: pl_master_daily. Move it into 02_ingestion.
2. Add an **Invoke pipeline** activity named ip_core_banking. On its **Settings** tab, create the connection it asks for (it stores your Fabric sign-in), then set Workspace ws-bank-dev and Pipeline pl_ingest_core_banking. Tick **Wait on completion**.
3. Add three more Invoke pipeline activities the same way, with no arrows between any of them:

| Activity name | Pipeline to call |
|---|---|
| `ip_bureau` | `pl_ingest_bureau_files` |
| `ip_crm` | `pl_ingest_crm_complaints` |
| `ip_fx` | `pl_ingest_fx_rates` |

4. Select **Save**, then **Run**.
5. Open **Monitor** in the left navigation bar. The master run is listed with its four child runs, all **Succeeded**. Monitor shows every run in the workspace, newest first, with status, start time and duration.

On a quiet day this run loads almost nothing: the core banking tables load 0 rows, the file pipelines find 0 new files, and only the FX daily call adds a row. That is what a healthy daily job looks like.

Two items are left out on purpose. pl_ingest_bank_holidays is a one-time load, and df_branch_targets only needs running when Finance sends a revised workbook.

### Step 33: Schedule the pipeline

1. In pl_master_daily, select **Schedule** on the **Home** tab.
2. Turn the schedule on. Set Repeat to **Daily**, choose a start time such as 02:00, set the start date, and choose your time zone.
3. Select **Apply**, then reopen **Schedule** to confirm the next run time.

The PostgreSQL load goes through the gateway on your machine, so that machine must be on, awake and running the gateway at the scheduled time. In a real bank the source is a server that never sleeps. For the course, pick a time when your laptop is on, or run the pipeline by hand.

### Step 34: Check the whole Bronze layer

1. In the lh_bronze SQL analytics endpoint, run:

```sql
SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo' ORDER BY TABLE_NAME;
```

2. 20 tables are listed.

| Bronze table | Source | Expected rows (fresh load) |
|---|---|---|
| 14 core banking tables | S01 PostgreSQL | `transactions about 1,023,714; customers 20,000; branches 50 per run` |
| `bank_holidays` | S05 CSV | 124 |
| `bureau_scores` | S02 CSV files | 214,500 |
| `crm_complaints` | S03 JSON files | 6,028 |
| `branch_targets` | S04 Excel | 3,600 |
| `fx_rates_raw` | S07 API, daily | 1 per daily run |
| `fx_rates_history_raw` | S07 API, history | 1 |

1. In sqldb_etl_control, run:

```sql
SELECT source_system, COUNT(*) AS files_logged, SUM(rows_loaded) AS rows_logged
FROM ctl.file_log GROUP BY source_system;

SELECT COUNT(*) AS table_loads FROM ctl.run_log;
```

2. The file log shows 12 bureau files and 61 CRM files. ctl.run_log holds 14 rows for each completed core banking run.

Bronze is complete. The next layers are the real-time card path (S06), then Silver, which de-duplicates the full tables, parses the JSON fields, applies SCD Type 2 to customer addresses and flags data-quality problems.

## Common errors

Every error below came up while building this lab.

| Error | Cause | Fix |
|---|---|---|
| `database "bank_core" does not exist` | The database was never created or was dropped. | Run python setup_postgres.py in the postgres folder of the source package. |
| `password authentication failed for user "postgres"` | The password given to the app or script is wrong. The app keeps it until it restarts. | Press Ctrl+C, run set PG_PASSWORD=<password>, then start the app again. |
| Invalid connection credentials (New connection) | `fabric_reader does not exist on the gateway machine, or the password is wrong.` | Run the Step 3 test on the gateway machine. Create the login there if the test fails. |
| Gateway offline, or not in the list | The gateway app is closed, or is signed in with another account. | Open the gateway app on the PostgreSQL machine and sign in with your work account. |
| `to_char is not a recognized built-in function name` | A PostgreSQL query was run in a Fabric SQL editor, which uses T-SQL. | Run PostgreSQL queries in DBeaver or pgAdmin. Fabric editors use CONVERT. |
| `CREATE SCHEMA must be the first statement in a batch` | Several statements ran together. | Run CREATE SCHEMA ctl; on its own first. |
| ForEach fails with a message that function length expects an array | First row only is selected in the Lookup. | Clear First row only and run again. |
| The output of activity lkp_new_watermark can't be referenced since it is not an ancestor | The arrow between the Lookup and the Copy is missing or points the wrong way. | Delete the arrow and draw it from the Lookup to the Copy, then paste the Copy query again. |
| Property rowsCopied doesn't exist | The Copy output has rowsRead, not rowsCopied. | Use @activity('cp_pg_to_bronze').output.rowsRead in the stored procedure parameter. |
| `SourceColumnIsNotDefinedInDeltaMetadata, column name: employee_id` | The Copy has a saved column mapping from one table, and the loop is running a different table. | Open the Copy Mapping tab and clear all columns. A table loop needs an empty mapping. |
| `last_watermark stays 1900-01-01 after a run` | The Stored procedure activity did not run or failed, or its parameters were not set. | Check the green On success arrow from the Copy, then re-import and set all five parameters. |
| `PathNotFound: the specified path does not exist` | Uploading a folder nested the files one level deeper than expected. | Expand the folders in the Explorer, note the real path, and use Browse to fill the file path in. |
| Procedure or function expects parameter @source_system, which was not supplied | A stored procedure parameter is listed but its value is empty. | Select Import on the activity, then fill in all four values. Type crm or credit_bureau as plain text. |
| `Invalid object name 'crm_complaints'` | The dbo. prefix is missing, or the endpoint has not caught up with a new table. | Use dbo.crm_complaints. If it is still missing, check the table exists in the lakehouse view and refresh. |
| `Could not find stored procedure '_source_file'` | Part of the query text was selected, or a column starting with an underscore was not quoted. | Click once in the editor so nothing is selected, and write [_source_file]. |
| `The column 'Name' of the table wasn't found (dataflow)` | The code was written for the Blob connector, which names columns differently from the Lakehouse connector. | Use the Lakehouse code in Step 27, keeping your own workspace and lakehouse IDs. |
| `InvalidQueriesMetadata (dataflow destination)` | The query is not fully evaluated, or another query in the dataflow is broken. | Select the last applied step, wait for the preview, delete unused queries, then save and reopen. |
| A failed run left Bronze half loaded | The Copy ran, but the watermark or file log was not saved. | Use Step 13 to reset Bronze and the watermarks, then run again. |
| Trial not available for your account | Your tenant does not offer a Fabric trial. | Ask a workspace admin in a tenant with a trial to add you as a Member, and open it with the tenant URL. |
