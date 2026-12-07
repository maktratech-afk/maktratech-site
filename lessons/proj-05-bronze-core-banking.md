---
title: Bronze 1: workspace and the incremental PostgreSQL load
tag: Project
date: 2026-12-07
summary: Create the workspace, a control database and one pipeline that loads 14 PostgreSQL tables with watermarks.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lessons 1 to 4 done: a Fabric trial is active and `bank_core` runs in PostgreSQL with the simulator at `http://localhost:5050`
- The **on-premises data gateway** installed and signed in on the same machine as PostgreSQL (download it from the Fabric **Manage connections and gateways** page)
- The unzipped `banking_source_data` package
- An **Azure subscription**, needed only for the storage account in Bronze 2
- Admin rights on your laptop, to install the gateway

## Overview

This lab loads every batch source of the Retail Banking Data Platform into the Bronze lakehouse. Bronze is raw and append only: data is stored as it arrives, and every row carries the pipeline run ID and load time, or the source file name. Cleaning starts in Silver.

| Part | Source | Method | Bronze target | Status |
|---|---|---|---|---|
| 1 | Workspace | Workspace, lakehouses, folders | `lh_bronze` | Tested |
| 2 | S01 Core banking (PostgreSQL) | Gateway, control tables, watermark pipeline | 14 tables with the source names | Tested |
| 3 | S05 Bank holidays (CSV) | Blob shortcut, one-time pipeline | `bank_holidays` | Tested |
| 4 | S02 Credit bureau (12 CSV files) | File log, Get metadata, ForEach | `bureau_scores` | Tested |
| 5 | S03 CRM complaints (JSON) | Same file-log pattern, JSON mapping | `crm_complaints` | Tested |
| 6 | S04 Branch targets (Excel) | Dataflow Gen2, unpivot | `branch_targets` | Tested |
| 7 | S07 FX rates (REST API) | Copy activity with REST connector | `fx_rates_raw, fx_rates_history_raw` | Tested |
| 8 | All batch sources | Master pipeline and schedule | none (orchestration) | Tested |

The real-time card path (S06) and the Silver and Gold layers are not part of this lab.

![Every batch source and how it reaches lh_bronze](img/bz-1.png)
## Part 1: Workspace and storage

### Step 1: Create the workspace

1. Open https://app.fabric.microsoft.com and sign in with your work or school account.
2. Select **Workspaces** > **New workspace**.
3. Name: ws-bank-dev. Expand **Advanced** and set **License mode** to **Trial**. Select **Apply**.
4. Select **New item** and check that **Lakehouse**, **Warehouse**, and **Data pipeline** are offered.

If these items are missing, the workspace is not on a trial capacity. Check **License mode** in **Workspace settings**.

### Step 2: Create the storage items and folders

1. Select **New item** > **Lakehouse**. Name: lh_bronze. Repeat for lh_silver.
2. Select **New item** > **Warehouse**. Name: wh_gold.
3. Select **New folder** and create the five folders below.

| Folder | Will hold |
|---|---|
| `01_storage` | `lh_bronze, lh_silver, wh_gold` |
| `02_ingestion` | Pipelines, dataflows, and the control database |
| `03_transformation` | Notebooks |
| `04_serving` | Semantic model and reports |
| `05_realtime` | Eventstream, Eventhouse, dashboard, and Activator |

4. Move the three items into 01_storage: select **...** next to an item > **Move**, or drag it onto the folder.

## Part 2: Core banking from PostgreSQL (S01)

One pipeline loads all 14 tables. A control table lists the tables, and a watermark per table remembers how far each load got, so after the first run only new and changed rows are copied.

### Step 3: Create the read-only PostgreSQL login

Fabric reads the source with a login that can only read, so a pipeline mistake cannot change bank data.

1. In DBeaver or pgAdmin, connect to the bank_core database as postgres. The grants must run inside bank_core.
2. Run:

```sql
CREATE ROLE fabric_reader LOGIN PASSWORD '<your password>';
GRANT CONNECT ON DATABASE bank_core TO fabric_reader;
GRANT USAGE ON SCHEMA core TO fabric_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA core TO fabric_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA core GRANT SELECT ON TABLES TO fabric_reader;
```

3. In Command Prompt on the same machine, test the login:

```bash
python -c "import psycopg2; c=psycopg2.connect(host='127.0.0.1', port=5432, user='fabric_reader', dbname='bank_core', password='<your password>'); cur=c.cursor(); cur.execute('select count(*) from core.branches'); print(cur.fetchone())"
```

4. The test prints (50,), the number of branches.

### Step 4: Create the Fabric connection to PostgreSQL

1. Select the gear icon at the top right > **Manage connections and gateways**.
2. Open the **On-premises data gateways** tab and check that your gateway shows **Online**.
3. Open the **Connections** tab > **New** > **On-premises**.
4. Enter the values below.

| Field | Value |
|---|---|
| Gateway cluster name | your gateway |
| Connection name | `conn_pg_bank_core` |
| Connection type | PostgreSQL |
| Server | `127.0.0.1:5432` |
| Database | `bank_core` |
| Authentication method | Basic |
| Username | `fabric_reader` |
| Password | the password from Step 3 |
| Encrypted connection | Not encrypted |

5. Select **Create**.

Use 127.0.0.1 and not localhost, which on some machines resolves to the IPv6 address ::1. The server name is resolved on the machine where the gateway runs.

### Step 5: Create the control database

1. In ws-bank-dev, select **New item** > **SQL database**. Name: sqldb_etl_control. Select **Create**.
2. Move the database into the 02_ingestion folder.
3. Select **New query** and run:

```sql
SELECT DB_NAME() AS db;
```

4. One row is returned with the database name.

A trial capacity allows three SQL databases in total.

### Step 6: Create the control tables

1. Select **New query**. Run this statement on its own:

```sql
CREATE SCHEMA ctl;
```

2. Run the following in one go:

```sql
CREATE TABLE ctl.source_table_config (
    table_id         INT IDENTITY(1,1) PRIMARY KEY,
    source_system    VARCHAR(30) NOT NULL,
    source_schema    VARCHAR(30) NOT NULL,
    source_table     VARCHAR(60) NOT NULL,
    primary_key      VARCHAR(60) NOT NULL,
    load_type        VARCHAR(12) NOT NULL
    CHECK (load_type IN ('INCREMENTAL','FULL')),
    watermark_column VARCHAR(40) NULL,
    load_order       INT NOT NULL,
    is_active        BIT NOT NULL DEFAULT 1
);

CREATE TABLE ctl.watermark (
    table_id             INT PRIMARY KEY
    REFERENCES ctl.source_table_config(table_id),
    last_watermark       DATETIME2(6) NOT NULL DEFAULT '1900-01-01',
    last_success_utc     DATETIME2(3) NULL,
    rows_loaded_last_run BIGINT NULL
);

CREATE TABLE ctl.run_log (
    run_log_id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    pipeline_run_id VARCHAR(60) NOT NULL,
    table_id        INT NOT NULL
    REFERENCES ctl.source_table_config(table_id),
    started_utc     DATETIME2(3) NOT NULL,
    finished_utc    DATETIME2(3) NULL,
    status          VARCHAR(12) NOT NULL,
    rows_copied     BIGINT NULL,
    error_message   VARCHAR(2000) NULL
);

INSERT INTO ctl.source_table_config
(source_system, source_schema, source_table, primary_key,
    load_type, watermark_column, load_order) VALUES
('core_banking','core','branches','branch_id','FULL',NULL,1),
('core_banking','core','employees','employee_id','FULL',NULL,2),
('core_banking','core','customers','customer_id','INCREMENTAL','updated_at',3),
('core_banking','core','customer_addresses','address_id','INCREMENTAL','updated_at',4),
('core_banking','core','products','product_id','FULL',NULL,5),
('core_banking','core','accounts','account_id','INCREMENTAL','updated_at',6),
('core_banking','core','account_holders','account_id,customer_id','INCREMENTAL','created_at',7),
('core_banking','core','cards','card_id','INCREMENTAL','updated_at',8),
('core_banking','core','merchant_categories','mcc_code','FULL',NULL,9),
('core_banking','core','merchants','merchant_id','INCREMENTAL','updated_at',10),
('core_banking','core','transactions','transaction_id','INCREMENTAL','updated_at',11),
('core_banking','core','loan_applications','application_id','INCREMENTAL','updated_at',12),
('core_banking','core','loans','loan_id','INCREMENTAL','updated_at',13),
('core_banking','core','loan_repayments','repayment_id','INCREMENTAL','updated_at',14);

INSERT INTO ctl.watermark (table_id)
SELECT table_id FROM ctl.source_table_config;
```

3. Verify:

```sql
SELECT c.load_order, c.source_table, c.load_type,
c.watermark_column, w.last_watermark
FROM ctl.source_table_config c
JOIN ctl.watermark w ON w.table_id = c.table_id
ORDER BY c.load_order;
```

4. 14 rows are returned: 10 with INCREMENTAL, 4 with FULL. Every last_watermark is 1900-01-01.

Each table follows one of three rules.

| Rule | Tables | Reason |
|---|---|---|
| Full reload | `branches, employees, products, merchant_categories` | Only 25 to 600 rows each, so copying all is cheaper than tracking |
| Incremental on updated_at | `customers, customer_addresses, accounts, cards, merchants, transactions, loan_applications, loans, loan_repayments` | A trigger in PostgreSQL refreshes updated_at on every change |
| Incremental on created_at | `account_holders` | The table has no updated_at, and the simulator only inserts into it |

The pipeline reads ctl.source_table_config and never changes it. It updates ctl.watermark after each successful copy and adds one row per table per run to ctl.run_log. The date 1900-01-01 is the only value typed by hand: it means nothing has been loaded yet.

### Step 7: Create the stored procedure

1. In sqldb_etl_control, select **New query** and run:

```sql
CREATE OR ALTER PROCEDURE ctl.usp_update_watermark
@table_id INT,
@new_wm VARCHAR(30) = NULL,
@rows_copied BIGINT,
@pipeline_run_id VARCHAR(60),
@duration_sec INT
AS
BEGIN
SET NOCOUNT ON;
UPDATE ctl.watermark
SET last_watermark = COALESCE(
    TRY_CONVERT(DATETIME2(6), NULLIF(@new_wm, '')), last_watermark),
last_success_utc = SYSUTCDATETIME(),
rows_loaded_last_run = @rows_copied
WHERE table_id = @table_id;

INSERT INTO ctl.run_log
(pipeline_run_id, table_id, started_utc,
    finished_utc, status, rows_copied)
VALUES (@pipeline_run_id, @table_id,
    DATEADD(SECOND, -@duration_sec, SYSUTCDATETIME()),
    SYSUTCDATETIME(), 'SUCCEEDED', @rows_copied);
END;
```

For a full table the new watermark is empty, so the procedure keeps the old watermark and only writes the log row.

### Step 8: Create the pipeline and read the table list

1. In ws-bank-dev, select **New item** > **Data pipeline**. Name: pl_ingest_core_banking. Move it into 02_ingestion.
2. On the **Activities** tab, add a **Lookup** activity. On the **General** tab, rename it lkp_get_table_config.
3. On the **Settings** tab:

- Connection: sqldb_etl_control
- Use query: **Query**, then paste the statement below

- **Clear** First row only

```sql
SELECT c.table_id, c.source_schema, c.source_table, c.primary_key,
c.load_type, c.watermark_column,
CONVERT(VARCHAR(30), w.last_watermark, 121) AS last_watermark
FROM ctl.source_table_config c
JOIN ctl.watermark w ON w.table_id = c.table_id
WHERE c.is_active = 1 AND c.source_system = 'core_banking'
ORDER BY c.load_order;
```

4. Select **Save**, then **Run**. Wait for the status **Succeeded**.
5. On the **Output** tab, select the output icon next to the activity name.
6. The output shows "count": 14 and a value array of 14 items. The first item is branches with last_watermark 1900-01-01 00:00:00.000000.

First row only must be cleared. If it is selected, the output has no value array and the ForEach in the next step fails.

### Step 9: Add the loop, the watermark lookup, the copy, and the bookmark update

![The core banking pipeline: read the table list, then for each table find the newest change, copy, and save the bookmark](img/bz-2.png)

1. Add a **ForEach** activity named fe_each_table. Drag the green **On success** arrow from lkp_get_table_config to it.
2. On its **Settings** tab, tick **Sequential** and set **Items** to dynamic content:

```text
@activity('lkp_get_table_config').output.value
```

3. Select the pencil icon inside the ForEach to open its inner canvas. Everything below is built there.
4. Add a **Lookup** named lkp_new_watermark. On its **Settings** tab, set Connection to conn_pg_bank_core and Use query to **Query**. Leave **First row only** selected. Paste this as dynamic content:

```text
@if(equals(item().load_type,'INCREMENTAL'), concat('SELECT COALESCE(to_char(MAX(', item().watermark_column, '), ''YYYY-MM-DD HH24:MI:SS.US''), ''', item().last_watermark, ''') AS new_wm FROM ', item().source_schema, '.', item().source_table), 'SELECT '''' AS new_wm')
```

5. Add a **Copy data** activity named cp_pg_to_bronze. Drag the green **On success** arrow **from `lkp_new_watermark` to `cp_pg_to_bronze`**. The arrow must start at the Lookup and end at the Copy.
6. On the Copy **Source** tab, set Connection to conn_pg_bank_core and Use query to **Query**. Paste this as dynamic content:

```text
@concat('SELECT * FROM ', item().source_schema, '.', item().source_table, if(equals(item().load_type, 'INCREMENTAL'), concat(' WHERE ', item().watermark_column, ' > ''', item().last_watermark, ''' AND ', item().watermark_column, ' <= ''', activity('lkp_new_watermark').output.firstRow.new_wm, ''''), ''))
```

7. Under **Additional columns**, add the two columns below.

| Name | Value (dynamic content) |
|---|---|
| `_ingested_at` | `@utcnow()` |
| `_pipeline_run_id` | `@pipeline().RunId` |

8. On the **Destination** tab, enter the values below.

| Field | Value |
|---|---|
| Connection | `lh_bronze` |
| Root folder | Tables |
| Schema | `dbo (only if the Schema box is shown)` |
| Table name | `@item().source_table (dynamic content)` |
| Table action | Append |

9. After the Copy, add a **Stored procedure** activity named sp_update_watermark. Drag the green **On success** arrow from cp_pg_to_bronze to it.
10. On its **Settings** tab, set Connection to sqldb_etl_control and Stored procedure name to ctl.usp_update_watermark. Select **Import**, then set the parameters below as dynamic content.

| Parameter | Type | Value |
|---|---|---|
| `table_id` | Int32 | `@item().table_id` |
| `new_wm` | String | `@activity('lkp_new_watermark').output.firstRow.new_wm` |
| `rows_copied` | Int64 | `@activity('cp_pg_to_bronze').output.rowsRead` |
| `pipeline_run_id` | String | `@pipeline().RunId` |
| `duration_sec` | Int32 | `@activity('cp_pg_to_bronze').output.copyDuration` |

11. **Leave the Copy Mapping tab empty.** Do not select **Import schemas** on this activity. The loop runs 14 tables with different columns, and a saved mapping from one table fails on the next with SourceColumnIsNotDefinedInDeltaMetadata.
12. Select **Save**.

The inner canvas reads left to right: lkp_new_watermark > cp_pg_to_bronze > sp_update_watermark.

The Lookup fixes the upper limit before the copy, because the simulator keeps writing while the copy runs. Rows newer than the limit wait for the next run and are not lost. The stored procedure runs only after the Copy succeeds, so a failed copy never moves the watermark.

### Step 10: Run the first load and check

1. In the simulator, stop auto mode. Keep the gateway machine awake.
2. Open pl_ingest_core_banking and select **Run**. The transactions table has over one million rows and takes several minutes. Wait for **Succeeded**.
3. In sqldb_etl_control, run:

```sql
SELECT c.load_order, c.source_table, c.load_type,
w.last_watermark, w.rows_loaded_last_run
FROM ctl.source_table_config c
JOIN ctl.watermark w ON w.table_id = c.table_id
ORDER BY c.load_order;

SELECT COUNT(*) AS log_rows FROM ctl.run_log;
```

4. The 10 incremental tables show a real timestamp in last_watermark. The 4 full tables still show 1900-01-01. rows_loaded_last_run for transactions is about 1,023,714, and log_rows is 14.
5. Open lh_bronze and expand **Tables**. 14 tables are listed. Switch the top-right dropdown to **SQL analytics endpoint**, select **New SQL query**, and run:

```sql
SELECT 'transactions' AS table_name, COUNT(*) AS row_count FROM dbo.transactions
UNION ALL SELECT 'customers', COUNT(*) FROM dbo.customers
UNION ALL SELECT 'accounts', COUNT(*) FROM dbo.accounts
UNION ALL SELECT 'branches', COUNT(*) FROM dbo.branches;
```

| table_name | row_count (fresh load) |
|---|---|
| transactions | 1,023,714 |
| customers | 20,000 |
| accounts | 35,000 |
| branches | 50 |

6. Check the load metadata:

```sql
SELECT TOP 5 transaction_id, txn_type, channel, amount, status,
updated_at, [_ingested_at], [_pipeline_run_id]
FROM dbo.transactions;
```

7. Every row shows the same _pipeline_run_id and an _ingested_at time.
8. Select **...** next to transactions > **View files**. The folder holds .parquet files and a _delta_log folder, which is the Delta transaction log.

### Step 11: Test a run with no changes (0 rows)

1. In the simulator, check that auto mode is off. Note the three counts from Step 10 for transactions, customers, and branches.
2. Run pl_ingest_core_banking again and wait for **Succeeded**. It finishes much faster than the first run.
3. Run the first query from Step 10 again.

| Tables | Expected after the run |
|---|---|
| The 10 incremental tables | `rows_loaded_last_run is 0 and last_watermark is unchanged` |
| The 4 full tables | `rows_loaded_last_run is their full row count, for example 50 for branches` |

4. Run the Bronze count query again. transactions and customers are unchanged. branches doubles to 100, because a full table is appended again on every run.

Use the dbo. prefix on Bronze tables in the SQL analytics endpoint, and square brackets around column names that start with an underscore, such as [_ingested_at].

Bronze keeps every load, so the full tables hold one snapshot per run. Silver removes the duplicates.

### Step 12: Test a run with one new row (1 row)

1. In the simulator at http://localhost:5050, open **Branch desk** and post one deposit on any account ID, for example 1.
2. Run pl_ingest_core_banking and wait for **Succeeded**.
3. Run the first query from Step 10 again.
5. For a larger test, enter 200 in **Run a batch now** and select **Run events**, then run the pipeline again. About 78% of simulator events are transactions, so transactions loads about 150 to 160 rows, not one million.
6. In the lh_bronze SQL analytics endpoint, run:

```sql
SELECT [_pipeline_run_id], COUNT(*) AS rows_loaded
FROM dbo.transactions
GROUP BY [_pipeline_run_id];
```

7. One run ID holds about one million rows (the first load). The other run IDs hold only the new rows.

### Step 13 (optional): Reset Bronze and start over

Use this when a load failed halfway, or to repeat the demo from a clean state.

1. In ws-bank-dev, select **New item** > **Notebook**. Name: nb_reset_bronze. Move it into 03_transformation.
2. In the **Explorer** pane, attach lh_bronze as the default lakehouse.
3. Run this in one cell:

```text
tables = ["branches","employees","customers","customer_addresses","products",
          "accounts","account_holders","cards","merchant_categories","merchants",
          "transactions","loan_applications","loans","loan_repayments"]
for t in tables:
    spark.sql(f"DROP TABLE IF EXISTS {t}")
```

4. In sqldb_etl_control, run:

```sql
UPDATE ctl.watermark
SET last_watermark = '1900-01-01', last_success_utc = NULL, rows_loaded_last_run = NULL;
DELETE FROM ctl.run_log;
```

5. Refresh lh_bronze. The **Tables** area is empty. Run the pipeline again for a clean first load.

Resetting only the Bronze tables, without the watermarks, would make the next run copy only new rows and leave Bronze incomplete.
