---
title: Settlement intake 3: outbound control file and archive
tag: Project
date: 2026-12-07
summary: Write the _PROCESSED file, move processed files from landing to archive and delete them from landing.
---

## Overview

In Part 2, the pipeline PL_Settlement_Intake was built up to the reconciliation stored procedure. This part completes the pipeline with two final stages.

| Stage | What happens | Activities |
|---|---|---|
| Outbound control file | Write a _PROCESSED file listing each file processed, the rows loaded, and the status | Copy data (Azure SQL to ADLS) |
| Archive | Move the processed files from the landing folder to the archive folder | Copy data, Delete |

Parent pipeline PL_Settlement_Intake at the end of this part:

```text
UNTIL_WaitForManifest --on failure--> FAIL_NoPartnerFiles
-> GM_ListFiles
-> FILTER_CsvFiles
-> FOREACH_File
EXEC_ProcessFile -> AV_ProcessedFile
-> SV_RunSummary
-> COPY_ClaimsRef
-> SP_Reconcile
-> COPY_ProcessedFile
-> COPY_ToArchive
-> DEL_Landing
```

All activities added in this part go on the main canvas of PL_Settlement_Intake. The breadcrumb above the canvas must show only PL_Settlement_Intake, not PL_Settlement_Intake > FOREACH_File. The ForEach contains only EXEC_ProcessFile and AV_ProcessedFile.

## Prerequisites
- Parts 1 and 2 completed, with a successful run of PL_Settlement_Intake up to SP_Reconcile

## Step 1: Prepare the landing folder

A previous run moves SALVAGE_20261011.csv to the quarantine folder. Restore it so the landing folder has all five files.

1. In the Azure portal, open your storage account > **Containers** > settlements.
2. Open quarantine/2026/10/11/, select SALVAGE_20261011.csv, and select **Copy**.
3. Open landing/2026/10/11/ and select **Paste**. If Copy is not available, select **Upload** and upload SALVAGE_20261011.csv from the lab files.
4. Confirm that landing/2026/10/11/ contains these five files:

- BANK_20261011.csv

- TPA_20261011.csv

- REPAIR_20261011.csv

- SALVAGE_20261011.csv

- _MANIFEST_20261011.ctl

## Step 2: Create the control file dataset

The outbound control file uses a pipe character between values and has no header row, so it needs its own dataset.

1. In Data Factory Studio, select **Author**. Next to **Datasets**, select **…** > **New dataset**.
2. Select **Azure Data Lake Storage Gen2** > **Continue** > **DelimitedText** > **Continue**.
3. Name: DS_ADLS_ControlFile. Linked service: your ADLS Gen2 linked service. Clear **First row as header**. Import schema: **None**. Select **OK**.
4. On the **Parameters** tab, select **+ New** and add folderPath (String) and fileName (String).
5. On the **Connection** tab:

- File system: settlements

- Directory: @dataset().folderPath

- File name: @dataset().fileName

- Column delimiter: **Pipe (|)**

- Quote character: **No quote character**

6. Select **Save all**.

## Step 3: Write the outbound control file

The pipeline reads fin.file_audit, which is filled by the stored procedure, and writes one line per file to the outbound folder. Downstream teams use this file to know that processing is complete.

```text
BANK_20261011.csv|25|LOADED
REPAIR_20261011.csv|15|LOADED
SALVAGE_20261011.csv|0|QUARANTINED
TPA_20261011.csv|20|LOADED
```

1. Open PL_Settlement_Intake. Confirm the breadcrumb shows only PL_Settlement_Intake.
2. From **Move & transform**, drag **Copy data** to the right of SP_Reconcile. Name: COPY_ProcessedFile
3. Connect SP_Reconcile to COPY_ProcessedFile with the **On success** (green) arrow.
4. On the **Source** tab:

- Source dataset: DS_AzureSQL_Table

- schemaName: fin

- tableName: file_audit

- Use query: **Query**

5. Select the Query box > **Add dynamic content** and enter:

```sql
SELECT file_name, rows_loaded, status FROM fin.file_audit WHERE file_name LIKE '%@{formatDateTime(pipeline().parameters.runDate, 'yyyyMMdd')}%'
```

6. On the **Sink** tab, select Sink dataset DS_ADLS_ControlFile.
7. Select the **folderPath** box > **Add dynamic content** and enter:

```text
@concat('outbound/', formatDateTime(pipeline().parameters.runDate, 'yyyy/MM/dd'))
```

8. Select the **fileName** box > **Add dynamic content** and enter:

```text
@concat('_PROCESSED_', formatDateTime(pipeline().parameters.runDate, 'yyyyMMdd'), '.ctl')
```

9. Select **Save all**.

Each property has its own expression box. Enter only that property’s expression in each box. The outbound folder is created automatically on the first run.

## Step 4: Copy the files to the archive folder

Processed files are kept in the archive folder for audit and reprocessing. The whole landing folder is copied as-is using the Binary folder dataset.

1. On the main canvas, drag **Copy data** to the right of COPY_ProcessedFile. Name: COPY_ToArchive
2. Connect COPY_ProcessedFile to COPY_ToArchive with the **On success** arrow.
3. On the **Source** tab, select Source dataset DS_ADLS_Folder.
4. Select the **folderPath** box > **Add dynamic content** and enter:

```text
@concat('landing/', formatDateTime(pipeline().parameters.runDate, 'yyyy/MM/dd'))
```

5. On the **Sink** tab, select Sink dataset DS_ADLS_Folder.
6. Select the **folderPath** box > **Add dynamic content** and enter:

```text
@concat('archive/', formatDateTime(pipeline().parameters.runDate, 'yyyy/MM/dd'))
```

7. Select **Save all**.

## Step 5: Delete the files from the landing folder

After the files are archived, they are removed from the landing folder so they are not loaded again. The Delete runs only if the archive copy succeeds.

1. On the main canvas, from **General**, drag **Delete** to the right of COPY_ToArchive. Name: DEL_Landing
2. Connect COPY_ToArchive to DEL_Landing with the **On success** arrow.
3. On the **Source** tab, select Dataset DS_ADLS_Folder.
4. Select the **folderPath** box > **Add dynamic content** and enter:

```text
@concat('landing/', formatDateTime(pipeline().parameters.runDate, 'yyyy/MM/dd'))
```

5. Clear **Recursively**.
6. On the **Logging settings** tab, clear **Enable logging**.
7. Select **Save all**.

Before running, confirm the main canvas matches the pipeline shown in the Overview: one straight line from UNTIL_WaitForManifest to DEL_Landing, with only EXEC_ProcessFile and AV_ProcessedFile inside FOREACH_File.

## Step 6: Test the complete pipeline

1. Select **Monitor** > **Pipeline runs** and confirm no run of PL_Settlement_Intake is **In progress**.
2. Open PL_Settlement_Intake and select **Debug**. Keep runDate as 2026-10-11 and select **OK**.
3. Wait for the pipeline status to show **Succeeded**.

### Verify storage

| Folder | Expected content |
|---|---|
| outbound/2026/10/11/ | _PROCESSED_20261011.ctl |
| archive/2026/10/11/ | BANK_20261011.csv, TPA_20261011.csv, REPAIR_20261011.csv, _MANIFEST_20261011.ctl |
| quarantine/2026/10/11/ | SALVAGE_20261011.csv |
| landing/2026/10/11/ | Empty, or the folder no longer exists |

Open outbound/2026/10/11/_PROCESSED_20261011.ctl and select the **Edit** tab, or download it and open it in a text editor. It contains one line per file with the file name, rows loaded, and status.

### Verify the database

```sql
SELECT file_name, partner, rows_loaded, status FROM fin.file_audit ORDER BY file_name;
SELECT source_system, recon_status, COUNT(*) AS cnt
FROM fin.settlement_ledger
GROUP BY source_system, recon_status
ORDER BY source_system, recon_status;
```

### Running the pipeline again

After a successful run, the landing folder is empty. Before running again:

1. Open archive/2026/10/11/, select all files, and select **Copy**. Open landing/2026/10/11/ and select **Paste**.
2. Open quarantine/2026/10/11/, copy SALVAGE_20261011.csv, and paste it into landing/2026/10/11/.
3. Confirm the landing folder contains all five files, then select **Debug**.
## Check yourself

Try to answer each question before you open it.

??? Why write a _PROCESSED control file?
Downstream teams need proof of what was loaded, how many rows and with what status. It is the same contract the partners use, in the other direction.
???

??? Why archive files after the load and not delete them?
Archived files are the audit trail and the input for reprocessing. Bronze and Silver can be rebuilt from them when a rule changes.
???
