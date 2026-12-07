---
title: Bronze 2: holidays shortcut, credit bureau files and CRM complaints
tag: Project
date: 2026-12-07
summary: Use a shortcut for reference data and a file-log pattern so only new CSV and JSON files are loaded.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Bronze 1 done: `ws-bank-dev`, `lh_bronze`, and the control database `sqldb_etl_control` exist
- The 14 PostgreSQL tables are loaded into `lh_bronze`
- An Azure subscription for the storage account in Part 3 of this lesson
- The unzipped `banking_source_data` folder (files in `05_reference`, `02_credit_bureau` and `03_crm_complaints`)

## Part 3: Bank holidays through a Blob shortcut (S05)

The holidays file lives in an Azure storage account, outside Fabric. A shortcut shows it inside the lakehouse without copying it, and a small pipeline then lands it as a Bronze table. This is the only source that uses a shortcut, so you see the difference between pointing at data and copying it.

### Step 14: Create the storage account and upload the file

1. In the Azure portal, search for **Storage accounts** and select **Create**.
2. On the **Basics** tab, enter the values below.

| Field | Value |
|---|---|
| Resource group | create new, for example rg-fabric-bank-dev |
| Storage account name | lowercase letters and digits only, 3 to 24 characters, unique in Azure |
| Region | the same region as your Fabric capacity keeps it simple |
| Primary service | Azure Blob Storage or Azure Data Lake Storage Gen2 |
| Primary workload | General purpose |
| Performance | Standard |
| Redundancy | Locally-redundant storage (LRS), the cheapest option |

3. On the **Advanced** tab, leave **Enable hierarchical namespace** unticked and do not enable SFTP. SFTP is charged by the hour while enabled, even when idle. Leave the access tier on **Hot**.
4. Select **Review + create** > **Create**.
5. Open the account. Select **Data storage** > **Containers** > **+ Container**. Name: reference. Select **Create**.
6. Open the container, select **Upload**, and choose 05_reference/bank_holidays.csv from the source package.
7. Select **Security + networking** > **Access keys** > **Show** next to key1 and copy the key. Treat it as a password.

### Step 15: Create the shortcut in lh_bronze

1. Open lh_bronze. In the **Explorer**, select **Files** > **...** > **New shortcut**.
2. Under **External sources**, select **Azure Blob Storage**.
3. Enter the values below.

| Field | Value |
|---|---|
| Account name or URL | your storage account name |
| Connection | Create new connection |
| Connection name | `conn_blob_fabricsource` |
| Authentication kind | Account key |
| Account key | the key from Step 14 |

4. Select **Next**, tick the container reference, select **Next**, and then **Create**. Name the shortcut reference.
5. Expand Files > reference. The file bank_holidays.csv is listed, although nothing was copied into OneLake. The folder icon carries a small link badge, which marks it as a shortcut.

Azure Blob Storage shortcuts are in public preview, so screens may differ slightly. A shortcut points to a container or folder, not to a single file.

### Step 16: Load the holidays into a Bronze table

1. In ws-bank-dev, select **New item** > **Data pipeline**. Name: pl_ingest_bank_holidays. Move it into 02_ingestion.
2. Add a **Copy data** activity named cp_holidays_to_bronze.
3. On the **Source** tab, enter the values below.

| Field | Value |
|---|---|
| Connection | `lh_bronze` |
| Root folder | Files |
| File path | folder reference, file bank_holidays.csv |
| File format | DelimitedText |
| First row as header | ticked |

4. Under **Advanced** > **Additional columns**, add _ingested_at = @utcnow() and _pipeline_run_id = @pipeline().RunId.
5. On the **Destination** tab: Connection lh_bronze, Root folder **Tables**, Schema dbo, Table name bank_holidays, Table action **Append**.
6. Select **Save**, then **Run** once. Wait for **Succeeded**.
7. In the lh_bronze SQL analytics endpoint, run:

```sql
SELECT COUNT(*) AS holidays FROM dbo.bank_holidays;

SELECT TOP 5 holiday_date, holiday_name, holiday_type, [_ingested_at]
FROM dbo.bank_holidays ORDER BY holiday_date;
```

8. 124 rows are returned. The first holiday is 2024-01-13, Second Saturday.

Run this pipeline once. Append would add every row again on a second run.

## Part 4: Credit bureau files (S02)

The bureau sends one CSV file per month, 12 files in all, about 17,875 rows each. A file has no updated_at column, so the pipeline cannot ask what changed. Instead it keeps a log of the files it has loaded, and each run loads only the files that are not in that log.

![The file pipeline: list the folder, read the log, keep what is new, then copy and log each file](img/bz-3.png)

### Step 17: Create the landing folders and upload the files

1. Open lh_bronze. In the **Explorer**, select **Files** > **...** > **New subfolder**. Name: landing.
2. On your machine, create a folder named bureau and copy into it the files from 02_credit_bureau. To demonstrate the new-file test in Step 21, leave bureau_scores_202608.csv and bureau_scores_202609.csv out for now and add them later.
3. Select landing > **...** > **Upload** > **Upload folder** and choose your bureau folder. If the portal accepts only one file at a time, install **OneLake file explorer** for Windows and drag the files in instead.
4. **Check the real path before building anything.** Uploading a folder often creates a folder inside a folder, so the files can end up at landing/bureau/bureau or similar. Expand the folders in the Explorer and note the exact path. Use that path everywhere below.

### Step 18: Create the file log

1. In sqldb_etl_control, select **New query** and run this on its own:

```sql
CREATE TABLE ctl.file_log (
    file_log_id     BIGINT IDENTITY(1,1) PRIMARY KEY,
    source_system   VARCHAR(30)  NOT NULL,
    file_name       VARCHAR(200) NOT NULL,
    rows_loaded     BIGINT NULL,
    pipeline_run_id VARCHAR(60) NULL,
    loaded_utc      DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT uq_file_log UNIQUE (source_system, file_name)
);
```

2. In a new query, run this on its own:

```sql
CREATE OR ALTER PROCEDURE ctl.usp_log_file
@source_system VARCHAR(30),
@file_name VARCHAR(200),
@rows_loaded BIGINT,
@pipeline_run_id VARCHAR(60)
AS
BEGIN
SET NOCOUNT ON;
INSERT INTO ctl.file_log (source_system, file_name, rows_loaded, pipeline_run_id)
VALUES (@source_system, @file_name, @rows_loaded, @pipeline_run_id);
END;
```

3. Check what the control schema now holds:

```sql
SELECT s.name AS schema_name, t.name AS table_name
FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
WHERE s.name = 'ctl' ORDER BY t.name;
```

4. Four tables are listed: file_log, run_log, source_table_config, watermark.

One log table serves every file source. The source_system column keeps them apart, so the CRM pipeline in Part 5 uses the same table with the value crm.

### Step 19: Build pl_ingest_bureau_files

Build the activities in this order. The names matter, because the expressions refer to them.

1. In ws-bank-dev, select **New item** > **Data pipeline**. Name: pl_ingest_bureau_files. Move it into 02_ingestion.
2. **Activity 1.** Add a **Get metadata** activity. On the **General** tab name it gm_list_bureau_files. On the **Settings** tab:

| Field | Value |
|---|---|
| Connection | `lh_bronze` |
| Root folder | Files |
| File path | the bureau folder path from Step 17 |
| File format | DelimitedText |
| Field list | select Add > Child items |

3. **Activity 2.** Add a **Lookup** activity named lkp_loaded_files, with no arrow into it. On the **Settings** tab: Connection sqldb_etl_control, Use query **Query**, **First row only unticked**, and this query:

```sql
SELECT file_name FROM ctl.file_log WHERE source_system = 'credit_bureau';
```

4. **Activity 3.** Add a **Filter** activity named flt_new_files. Draw a green **On success** arrow into it from **both** gm_list_bureau_files and lkp_loaded_files. Set **Items** and **Condition** with Add dynamic content:

```text
@activity('gm_list_bureau_files').output.childItems
@and(equals(item().type,'File'), not(contains(string(activity('lkp_loaded_files').output.value), item().name)))
```

5. **Activity 4.** Add a **ForEach** activity named fe_each_file, with a green arrow from flt_new_files. Tick **Sequential** and set **Items** to:

```text
@activity('flt_new_files').output.Value
```

6. **Activity 5.** Select the pencil icon inside the ForEach. Add a **Copy data** activity named cp_bureau_to_bronze. On the **Source** tab:

| Field | Value |
|---|---|
| Connection | `lh_bronze` |
| Root folder | Files |
| File path, folder | the bureau folder path from Step 17 |
| File path, file name | Add dynamic content: @item().name |
| File format | DelimitedText |
| First row as header | ticked |

7. Under **Advanced** > **Additional columns**, add three columns:

| Name | Value (dynamic content) |
|---|---|
| `_source_file` | `@item().name` |
| `_ingested_at` | `@utcnow()` |
| `_pipeline_run_id` | `@pipeline().RunId` |

8. On the **Destination** tab: Connection lh_bronze, Root folder **Tables**, Schema dbo, Table name bureau_scores, Table action **Append**.
9. **Activity 6.** On the same inner canvas, add a **Stored procedure** activity named sp_log_file, with a green **On success** arrow from the Copy. On the **Settings** tab: Connection sqldb_etl_control, Stored procedure name ctl.usp_log_file. Select **Import**, then fill in all four parameters:

| Parameter | Type | Value |
|---|---|---|
| `source_system` | String | `credit_bureau  (plain text, no @, no quotes)` |
| `file_name` | String | `@item().name` |
| `rows_loaded` | Int64 | `@activity('cp_bureau_to_bronze').output.rowsRead` |
| `pipeline_run_id` | String | `@pipeline().RunId` |

10. Select **Save**.

Leave none of the four parameters empty. An empty one fails at run time with "Procedure or function expects parameter @source_system, which was not supplied", and the file is then copied but never logged.

The Filter result property is spelled Value with a capital V. If the dynamic content pane lists it differently, select the activity output in the pane and use what it inserts.

### Step 20: Run the first load and check

1. Select **Run** and wait for **Succeeded**. The fe_each_file output shows one iteration per file.
2. In sqldb_etl_control, run:

```sql
SELECT file_name, rows_loaded, pipeline_run_id, loaded_utc
FROM ctl.file_log WHERE source_system = 'credit_bureau'
ORDER BY file_name;
```

3. In the lh_bronze SQL analytics endpoint, run:

```sql
SELECT [_source_file], COUNT(*) AS rows_loaded
FROM dbo.bureau_scores
GROUP BY [_source_file]
ORDER BY [_source_file];

SELECT COUNT(*) AS total_rows FROM dbo.bureau_scores;
```

4. Each file holds 17,875 rows. Ten files give 178,750 rows, and all twelve give 214,500.

The column name _source_file starts with an underscore, so wrap it in square brackets in T-SQL. Without them the editor can read the line as a command and reports "Could not find stored procedure".

### Step 21: Test new files only

1. Run the pipeline again with nothing new. Open the **Output** tab and select the output icon on flt_new_files.
2. It shows ItemsCount equal to the number of files in the folder, and FilteredItemsCount **0**. fe_each_file has no iterations, and the row total is unchanged.
3. Upload the two held-back files to the bureau folder.
4. Run the pipeline. FilteredItemsCount is **2**, and only those two files are copied.
5. Run the Step 20 queries again. ctl.file_log holds 12 rows, and bureau_scores holds 214,500.

- FilteredItemsCount is the number to look at. It proves the filtering without opening anything else.

## Part 5: CRM complaints (S03)

The CRM system exports one JSON file per day, plus one history file. Each complaint carries a nested resolution object and a list of notes, which do not fit a flat table. Bronze keeps those two fields as JSON text and Silver parses them. The load uses the same file-log pattern as the bureau, with source_system set to crm.

| Item | Value |
|---|---|
| Files | 1 history file (5,475 complaints) and 60 daily files, 6,028 complaints in total |
| File names | `crm_complaints_history_until_20260831.json, and crm_complaints_20260901.json to crm_complaints_20261030.json` |
| Fields | `complaint_id, customer_ref, opened_at, channel, category, sub_category, priority, status, assigned_team, resolved_at, resolution, notes` |
| Nested fields | `resolution (object with code and compensation_inr, sometimes null) and notes (list of note_ts, author, text)` |
| Bronze table | `crm_complaints` |

### Step 22: Upload the CRM files

1. On your machine, create a folder named crm and copy the 61 files from 03_crm_complaints into it. To demonstrate the new-file test, leave the last ten daily files out and add them later.
2. In lh_bronze, select landing > **...** > **Upload** > **Upload folder** and choose your crm folder.
3. **Note the real path.** In the lab build the files landed at landing/crm/03_crm_complaints, one level deeper than expected. Expand the folders in the Explorer and use the exact path in every activity below.

### Step 23: Build pl_ingest_crm_complaints

1. Create a **Data pipeline** named pl_ingest_crm_complaints in 02_ingestion.
2. **Activity 1.** Add a **Get metadata** activity named gm_list_crm_files. Settings: Connection lh_bronze, Root folder **Files**, File path the CRM folder from Step 22, File format **JSON**, Field list **Child items**.
3. **Activity 2.** Add a **Lookup** named lkp_loaded_files, no arrow into it. Settings: Connection sqldb_etl_control, Use query **Query**, **First row only unticked**:

```sql
SELECT file_name FROM ctl.file_log WHERE source_system = 'crm';
```

4. **Activity 3.** Add a **Filter** named flt_new_files, with green arrows into it from both earlier activities. Items and Condition:

```text
@activity('gm_list_crm_files').output.childItems
@and(equals(item().type,'File'), not(contains(string(activity('lkp_loaded_files').output.value), item().name)))
```

5. **Activity 4.** Add a **ForEach** named fe_each_file, green arrow from the Filter, **Sequential** ticked:

```text
@activity('flt_new_files').output.Value
```

6. **Activity 5.** Inside the ForEach, add a **Copy data** named cp_crm_to_bronze. On the **Source** tab:

| Field | Value |
|---|---|
| Connection | `lh_bronze` |
| Root folder | Files |
| File path type | File path |
| File path, folder | the CRM folder from Step 22 |
| File path, file name | Add dynamic content: @item().name |
| File format | JSON |

7. Under **Advanced** > **Additional columns**, add _source_file = @item().name, _ingested_at = @utcnow(), and _pipeline_run_id = @pipeline().RunId.
8. On the **Destination** tab: Connection lh_bronze, Root folder **Tables**, Schema dbo, Table name crm_complaints, Table action **Append**.
9. **Mapping.** The import must read a real file, and it cannot resolve @item().name while you are editing. On the **Source** tab, temporarily replace the file name with a real one such as crm_complaints_20260901.json. On the **Mapping** tab, select **Import schemas**. Expand **Column flatten settings** and turn on **Treat struct as string** and **Treat array as string**, so resolution and notes arrive as JSON text. Then put @item().name back on the Source tab.
10. **Activity 6.** Inside the ForEach, add a **Stored procedure** named sp_log_file, with a green **On success** arrow from the Copy. Connection sqldb_etl_control, procedure ctl.usp_log_file, **Import**, then set all four parameters:

| Parameter | Type | Value |
|---|---|---|
| `source_system` | String | `crm  (plain text, no @, no quotes)` |
| `file_name` | String | `@item().name` |
| `rows_loaded` | Int64 | `@activity('cp_crm_to_bronze').output.rowsRead` |
| `pipeline_run_id` | String | `@pipeline().RunId` |

11. Select **Save**. Check that the file name on the Source tab is @item().name and not the typed file name, or every iteration copies the same file.

### Step 24: Run and check

1. Select **Run** and wait for **Succeeded**. 61 files run one at a time, so allow a few minutes.
2. In the lh_bronze SQL analytics endpoint, run:

```sql
SELECT COUNT(*) AS complaints, COUNT(DISTINCT [_source_file]) AS files
FROM dbo.crm_complaints;

SELECT TOP 3 complaint_id, customer_ref, status, resolution, notes
FROM dbo.crm_complaints;
```

3. 6,028 complaints across 61 files, or 5,924 across 51 files if you held ten back. resolution reads like {"code":"EXPLAINED","compensation_inr":250.0} and notes like a list in square brackets.
4. In sqldb_etl_control, check the log:

```sql
SELECT COUNT(*) AS files_logged FROM ctl.file_log WHERE source_system = 'crm';
```

5. The count matches the number of files loaded. If it is 0, the stored procedure parameters are not set.
6. Run the pipeline again. FilteredItemsCount is **0**, fe_each_file has no iterations, and the complaint count is unchanged.

Use the dbo. prefix on Bronze tables in the SQL analytics endpoint. Without it the editor may report "Invalid object name" even though the table exists. If a new table is not found at all, refresh the lakehouse first, because the endpoint can lag behind by a few seconds.
