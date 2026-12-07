---
title: Databricks 2: the Bronze notebook explained
tag: Project
date: 2026-12-07
summary: Purpose, design rules and a walkthrough of 01_bronze.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson 12 done: `00_setup` has run, the `insurance` catalog exists and the archive folder holds BANK, TPA and REPAIR files
- The notebook `01_bronze` imported into your Databricks workspace (from the notebooks zip in lesson 12)

## Purpose

The 01_bronze notebook loads the partner settlement files that Data Factory has moved to settlements/archive/ into three Bronze Delta tables in the insurance catalog. Bronze is the first layer of the lakehouse and stores the full history of every partner file exactly as it was received.

| Bronze table | Source files |
|---|---|
| insurance.bronze.bank_settlement | archive/yyyy/MM/dd/BANK_yyyyMMdd.csv |
| insurance.bronze.tpa_settlement | archive/yyyy/MM/dd/TPA_yyyyMMdd.csv |
| insurance.bronze.repair_invoice | archive/yyyy/MM/dd/REPAIR_yyyyMMdd.csv |

## Design rules for Bronze

| Rule | Reason |
|---|---|
| Every column is stored as text | Partner files can contain values such as $1,250.50, N/A, or 11-Oct-2026. Storing everything as text means no row is ever rejected. Data types are corrected in Silver. |
| Append only | New files are added; existing rows are never updated, deleted, or truncated. Bronze is the audit trail of everything partners sent. |
| Each file is loaded once | COPY INTO records which files it has loaded. Running the notebook again loads only new files, so reruns never create duplicate rows. |
| Lineage columns are added | _source_file and _ingested_at record which file each row came from and when it was loaded. |
| Silver is rebuilt from Bronze | If a cleaning rule in Silver is wrong, the code is fixed and Silver is rebuilt from Bronze. Bronze itself is never changed. |

### Languages used in the notebook

The notebook is a Python notebook. Cells that start with %sql run as SQL. Both run on the same Spark engine.

| Cell type | Language | Used for |
|---|---|---|
| Python cell | Python with Databricks Utilities (dbutils) | Listing files in storage |
| %sql cell | Spark SQL | Creating tables, loading files with COPY INTO, and checking results |

%sql is a magic command. It tells Databricks to run that cell as SQL even though the notebook default language is Python. dbutils is the Databricks Utilities library, available in Python cells, for working with files, secrets, and widgets. It is not part of PySpark.

### Cell-by-cell walkthrough

## Step 1: Check the archived files (Python)

```text
base = "abfss://settlements@insuranceadls26.dfs.core.windows.net/archive/2026/10/"
for day in dbutils.fs.ls(base):
for f in dbutils.fs.ls(day.path):
print(day.name, f.name, f.size)
```

| Line | Language | What it does |
|---|---|---|
| base = "abfss://..." | Python | Stores the path of the October 2026 archive folder in a variable. abfss:// is the secure ADLS Gen2 protocol, settlements is the container, and insuranceadls26 is the storage account. |
| for day in dbutils.fs.ls(base): | Python + dbutils | Lists the day folders inside October (11/, 12/) and loops through each one. |
| for f in dbutils.fs.ls(day.path): | Python + dbutils | Lists the files inside each day folder. |
| print(day.name, f.name, f.size) | Python | Prints the day folder, file name, and size in bytes. |

Purpose: confirm that Data Factory has archived the files before loading them. Access works because the ext_settlements external location and the cred_insurance_adls storage credential allow Databricks to read this container without keys in the code.

Expected output: the BANK, TPA, and REPAIR CSV files and the manifest for each day folder.

## Step 2: Create the Bronze tables (SQL)

```text
%sql
CREATE TABLE IF NOT EXISTS insurance.bronze.bank_settlement;
CREATE TABLE IF NOT EXISTS insurance.bronze.tpa_settlement;
CREATE TABLE IF NOT EXISTS insurance.bronze.repair_invoice;
```

| Line | Language | What it does |
|---|---|---|
| %sql | Magic command | Runs the cell as SQL. |
| CREATE TABLE IF NOT EXISTS insurance.bronze.bank_settlement; | Spark SQL | Creates an empty Delta table in catalog insurance, schema bronze. IF NOT EXISTS makes it safe to rerun; an existing table and its data are left unchanged. |
| The other two lines | Spark SQL | Create the TPA and REPAIR tables in the same way. |

The tables are created without columns. COPY INTO adds the columns from the CSV header on the first load. The data is stored as Delta files in the lakehouse container, under the managed location of the insurance catalog.

Steps 3 to 5: Load the files with COPY INTO (SQL)

The three load cells are identical except for the target table and the file name prefix. The BANK cell is shown.

```text
%sql
COPY INTO insurance.bronze.bank_settlement
FROM (
SELECT *,
_metadata.file_name AS _source_file,
current_timestamp() AS _ingested_at
FROM 'abfss://settlements@insuranceadls26.dfs.core.windows.net/archive/'
)
FILEFORMAT = CSV
PATTERN = '*/*/*/BANK_*.csv'
FORMAT_OPTIONS ('header' = 'true', 'inferSchema' = 'false')
COPY_OPTIONS ('mergeSchema' = 'true');
```

| Line | Language | What it does |
|---|---|---|
| COPY INTO insurance.bronze.bank_settlement | Spark SQL | Target table. Rows are always inserted (appended); existing rows are never changed. |
| FROM ( SELECT *, | Spark SQL | Reads every column from each matching file. |
| _metadata.file_name AS _source_file, | Spark SQL | Adds the source file name to every row. _metadata is a hidden column Databricks provides for file sources. |
| current_timestamp() AS _ingested_at | Spark SQL | Adds the load time to every row. |
| FROM 'abfss://settlements@.../archive/' | Spark SQL | The folder to search. All date subfolders are searched. |
| FILEFORMAT = CSV | Spark SQL | The source files are CSV. |
| PATTERN = '*/*/*/BANK_*.csv' | Spark SQL | Selects files three folders below archive/ (year/month/day) whose names start with BANK_. Other partners and the manifest are ignored. |
| 'header' = 'true' | Spark SQL | The first line of each file holds the column names. |
| 'inferSchema' = 'false' | Spark SQL | Keeps every column as text, so no value is rejected. |
| 'mergeSchema' = 'true' | Spark SQL | Adds the columns on the first load, and adds any new column a partner introduces later, instead of failing. |

### How the append and file tracking work

| Run | Files in archive | Action | Rows in table |
|---|---|---|---|
| Day 1 | BANK_20261011.csv | Loads the new file | 25 |
| Day 2 | BANK_20261011.csv, BANK_20261012.csv | Skips Day 1, loads Day 2 | 40 |
| Rerun | Same two files | Skips both | 40 |

The result of each load shows num_affected_rows (rows inserted in this run) and num_skipped_corrupt_files. A value of 0 rows on a rerun is expected.

Adding 'force' = 'true' to COPY_OPTIONS reloads files that were already loaded. It appends the rows again and creates duplicates, so it is not used for Bronze.

### Pattern and folder structure

The * in the pattern matches any folder name, so new days, months, and years are picked up automatically. The pattern depends on the folder depth: files must be exactly three folders below archive/. Data Factory builds this path from runDate as archive/yyyy/MM/dd/, so the structure is fixed. If the Data Factory archive path changes, the pattern must be changed at the same time.

| Path below archive/ | Matched |
|---|---|
| 2026/11/01/BANK_20261101.csv | Yes |
| 2027/01/05/BANK_20270105.csv | Yes |
| 2026-10-12/BANK_20261012.csv | No (one folder level) |
| 2026/10/12/bank_20261012.csv | No (lowercase prefix) |

## Step 6: Check total row counts (SQL)

```text
%sql
SELECT 'bank' AS tbl, COUNT(*) AS cnt FROM insurance.bronze.bank_settlement
UNION ALL SELECT 'tpa', COUNT(*) FROM insurance.bronze.tpa_settlement
UNION ALL SELECT 'repair', COUNT(*) FROM insurance.bronze.repair_invoice;
```

| Line | Language | What it does |
|---|---|---|
| SELECT 'bank' AS tbl, COUNT(*) ... | Spark SQL | Counts all rows in the bank table and labels the result bank. |
| UNION ALL SELECT ... | Spark SQL | Adds the TPA and REPAIR counts as extra rows in the same result. |

Expected after Day 1 and Day 2: bank 40, tpa 30, repair 23.

## Step 7: Check row counts per file (SQL)

```text
%sql
SELECT 'bank' AS tbl, _source_file, COUNT(*) AS cnt FROM insurance.bronze.bank_settlement GROUP BY _source_file
UNION ALL
SELECT 'tpa', _source_file, COUNT(*) FROM insurance.bronze.tpa_settlement GROUP BY _source_file
UNION ALL
SELECT 'repair', _source_file, COUNT(*) FROM insurance.bronze.repair_invoice GROUP BY _source_file
ORDER BY tbl, _source_file;
```

| Line | Language | What it does |
|---|---|---|
| GROUP BY _source_file | Spark SQL | Counts rows for each source file separately, using the lineage column added during the load. |
| ORDER BY tbl, _source_file | Spark SQL | Sorts the result by table and file name. |

| tbl | _source_file | cnt |
|---|---|---|
| bank | BANK_20261011.csv | 25 |
| bank | BANK_20261012.csv | 15 |
| repair | REPAIR_20261011.csv | 15 |
| repair | REPAIR_20261012.csv | 8 |
| tpa | TPA_20261011.csv | 20 |
| tpa | TPA_20261012.csv | 10 |

Each count must match the row count in that day’s manifest file. A missing file or a different count means a file was not loaded or was incomplete.

The Day 2 counts in Bronze are higher than the Day 2 rows loaded into Azure SQL. Data Factory skipped rows that could not be converted to SQL data types; Bronze keeps every row.

## Step 8: View the Day 2 bank rows (SQL)

```text
%sql
SELECT bank_ref, payment_id, claim_id, amount, settlement_date, status, _source_file
FROM insurance.bronze.bank_settlement
WHERE _source_file = 'BANK_20261012.csv';
```

Shows the raw Day 2 values that Silver will clean.

| Issue | Example value |
|---|---|
| Currency symbol and thousands separator | $1,250.50 |
| Mixed case and trailing spaces | cleared, Cleared , returned |
| Spaces around an ID | BNK202610120004 |
| Missing or placeholder values | blank claim_id, N/A, blank amount |
| Different date formats | 2026-10-11, 10/11/2026, 11-Oct-2026 |
| Invalid business values | negative amount, status PENDING |
| Exact duplicate row | BNK202610120013 appears twice |
| Status update from an earlier day | BNK202610110003 was CLEARED on Day 1 and is RETURNED on Day 2 |

## Common errors

| Error or result | Cause | Fix |
|---|---|---|
| DELTA_READ_TABLE_WITHOUT_COLUMNS | The table was created but no file has been loaded into it yet. | Confirm the files are listed in Step 1, run the COPY INTO cell for that table, and check num_affected_rows is greater than 0. |
| num_affected_rows is 0 on the first load | No files match the pattern. | Check the folder depth and file name prefix against the pattern. |
| Access or permission error on the abfss path | Missing role or external location. | Check the Storage Blob Data Contributor role on the access connector and the ext_settlements external location. |

### Scaling for large numbers of files

Each run lists every file under archive/ to find new ones. This is suitable for thousands of files. For larger volumes, two approaches are used:

- Load only the current day’s folder: pass the run date to the notebook and point COPY INTO at archive/yyyy/MM/dd/ with the pattern BANK_*.csv. Only that day’s files are listed.
- Auto Loader: an incremental file loader that tracks files with a checkpoint and can receive notifications of new files instead of listing folders. Suited to very large or continuous file volumes.
## Check yourself

Try to answer each question before you open it.

??? Why is Bronze append-only and each file loaded once?
Appending keeps history and an audit trail. Loading each file once makes a rerun safe and stops the pipeline creating duplicates.
???

??? COPY INTO or Auto Loader?
COPY INTO lists the folder and skips files it already loaded, which suits thousands of files. Auto Loader keeps a checkpoint and can use file notifications, which suits millions of files or continuous arrival.
???
