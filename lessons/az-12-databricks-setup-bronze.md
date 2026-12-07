---
title: Databricks 1: workspace, Unity Catalog access and Bronze
tag: Project
date: 2026-12-07
summary: Create the workspace, compute, storage credential and external locations, then load the first Bronze tables.
---

![The platform](img/az-arch.png)

## Overview

The Data Factory pipeline PL_Settlement_Intake processes partner files every night, loads them into Azure SQL for daily reconciliation, and moves them to settlements/archive/. In this lab, Azure Databricks reads the archived files and builds analytics tables that keep the full history of every file received.

```text
Partners -> landing/ -> Data Factory -> Azure SQL (daily reconciliation)
                                     -> archive/
                                           |
                                           v
                         Databricks:  Bronze  -> Silver  -> Gold
                                      (raw)      (clean)    (summaries)
                                           |
                                           v
                         Stored as Delta tables in ADLS (lakehouse container)
```

| Layer | Contents |
|---|---|
| Bronze | Raw copy of every partner file as received, with all columns as text, plus the source file name and load time |
| Silver | Cleaned data with correct data types, duplicates removed, and data quality issues flagged |
| Gold | Summary tables for reporting |

This part covers the workspace setup and the Bronze layer.

## Prerequisites
- Data Factory labs completed, with BANK_20261011.csv, TPA_20261011.csv, and REPAIR_20261011.csv in settlements/archive/2026/10/11/
- Storage account insuranceadls<your initials> with hierarchical namespace enabled
- Azure Cost Control Guide reviewed and a budget alert created

## Step 1: Create the Databricks workspace

```text
In the Azure portal, search for **Azure Databricks**  and select **+ Create**.
```

```text
On the **Basics**  tab:
```

- 

- 

- 

- 

- 

```text
On the **Networking**  tab:
```

- 

- 

```text
Leave the other tabs at their defaults. Select **Review + create**, then **Create**.
```

```text
When the deployment is complete, select **Go to resource**  > **Launch Workspace**.
```

Databricks creates the managed resource group automatically. Do not change or delete resources inside it.

## Step 2: Create the compute

```text
In the Databricks workspace, select **Compute**  > **All-purpose compute**  > **Create compute**.
```

```text
Enter:
```

- 

- 

- 

- 

- 

- 

- 

- 

```sql
Select **Create**. Wait until the compute shows a green status.
```

Notebooks in this lab can also run on **Serverless** compute. Select Serverless from the **Connect** list in the notebook instead of cl-insurance-dev. Terminate cl-insurance-dev at the end of each session (**Compute** > select the compute > **Terminate**).

If compute creation fails with a quota error, select the other node type listed above.

## Step 3: Give Databricks access to ADLS

### Grant the access connector a role on the storage account

```text
In the Azure portal, search for **Access Connectors for Azure Databricks**.
```

```text
Open unity-catalog-access-connector in rg-dbw-insurance-dev-managed. If no connector is listed, select **+ Create**, enter Resource group rg-insurance-dev, Name ac-insurance-dev, the same region, and select **Review + create**  > **Create**, then open it.
```

```text
On the **Overview**  page, copy the **Resource ID**  and save it in a text editor.
```

```text
Open your storage account and select **Access control (IAM)**  > **+ Add**  > **Add role assignment**.
```

```text
Role: **Storage Blob Data Contributor**. Select **Next**.
```

```text
Assign access to: **Managed identity**. Select **+ Select members**.
```

```text
Managed identity: **Access Connector for Azure Databricks**. Select the connector, then **Select**.
```

```sql
Select **Review + assign**  twice.
```

### Create the storage credential

```text
In Databricks, select **Catalog**, then select the gear icon > **External data**  > **Credentials**  > **Create credential**.
```

```text
Enter:
```

- 

- 

- 

- 

```sql
Select **Create**.
```

A second credential named after the workspace may already be listed. It is created automatically by Databricks and is left unchanged.

### Create the external location for the settlement files

```text
In **External data**, select **External Locations**  > **Create external location**  > **Manual**.
```

```text
Enter:
```

- 

- 

- 

- 

```sql
Select **Create**, then **Test connection**.
```

```text
Confirm **Read**, **List**, **Write**, **Delete**, **Path Exists**, and **Hierarchical Namespace Enabled**  show **Success**.
```

```text
The **File Events**  checks show **Failed**. File events are optional and not used in this lab. Select **Force create**.
```

### Create the external location for the lakehouse tables

```text
In the Azure portal, open your storage account > **Containers**  > **+ Container**. Name: lakehouse. Select **Create**.
```

```text
In Databricks, select **External Locations**  > **Create external location**  > **Manual**.
```

```text
Enter:
```

- 

- 

- 

- 

```sql
Select **Create**  > **Test connection**  > **Force create**.
```

| Container | Contents |
|---|---|
| `settlements` | Partner files managed by Data Factory (landing, archive, quarantine, outbound) |
| `lakehouse` | Bronze, Silver, and Gold Delta tables created by Databricks |

## Step 4: Create the catalog and schemas (00_setup)

```sql
Select **Workspace**  > **Users**  > your user folder.
```

```sql
Select **Create**  > **Folder**. Name: insurance-lakehouse.
```

```text
Open the folder and select **Create**  > **Notebook**.
```

```text
Rename the notebook to 00_setup and set the language to **SQL**.
```

```sql
Select **Connect**  and choose **Serverless**  or cl-insurance-dev.
```

```text
Enter the following in the first cell and run it (**Shift + Enter**):
```

```sql
CREATE CATALOG IF NOT EXISTS insurance
MANAGED LOCATION 'abfss://lakehouse@insuranceadls<your initials>.dfs.core.windows.net/insurance';

CREATE SCHEMA IF NOT EXISTS insurance.bronze;
CREATE SCHEMA IF NOT EXISTS insurance.silver;
CREATE SCHEMA IF NOT EXISTS insurance.gold;

SHOW SCHEMAS IN insurance;
```

Expected result: bronze, default, gold, information_schema, silver. The catalog insurance and its schemas appear under **Catalog**, and the folder insurance is created in the lakehouse container.

## Step 5: Load the Bronze layer (01_bronze)

```bash
COPY INTO loads files from the archive folder into Delta tables. It keeps track of files already loaded, so running it again loads only new files and never creates duplicate rows. All columns are loaded as text. Two columns are added: _source_file (the file name) and _ingested_at (the load time).
```

```text
In the insurance-lakehouse folder, create a notebook named 01_bronze with language **SQL**, and connect it to compute.
```

```text
Cell 1: confirm the archived files are present.
```

```text
LIST 'abfss://settlements@insuranceadls<your initials>.dfs.core.windows.net/archive/2026/10/11/';
```

```text
Cell 2: create the Bronze tables.
```

```sql
CREATE TABLE IF NOT EXISTS insurance.bronze.bank_settlement;
CREATE TABLE IF NOT EXISTS insurance.bronze.tpa_settlement;
CREATE TABLE IF NOT EXISTS insurance.bronze.repair_invoice;
```

```text
Cell 3: load the BANK files.
```

```bash
COPY INTO insurance.bronze.bank_settlement
FROM (
  SELECT *,
         _metadata.file_name   AS _source_file,
         current_timestamp()   AS _ingested_at
  FROM 'abfss://settlements@insuranceadls<your initials>.dfs.core.windows.net/archive/'
)
FILEFORMAT = CSV
PATTERN = '*/*/*/BANK_*.csv'
FORMAT_OPTIONS ('header' = 'true', 'inferSchema' = 'false')
COPY_OPTIONS ('mergeSchema' = 'true');
```

```text
Cell 4: load the TPA files.
```

```bash
COPY INTO insurance.bronze.tpa_settlement
FROM (
  SELECT *,
         _metadata.file_name   AS _source_file,
         current_timestamp()   AS _ingested_at
  FROM 'abfss://settlements@insuranceadls<your initials>.dfs.core.windows.net/archive/'
)
FILEFORMAT = CSV
PATTERN = '*/*/*/TPA_*.csv'
FORMAT_OPTIONS ('header' = 'true', 'inferSchema' = 'false')
COPY_OPTIONS ('mergeSchema' = 'true');
```

```text
Cell 5: load the REPAIR files.
```

```bash
COPY INTO insurance.bronze.repair_invoice
FROM (
  SELECT *,
         _metadata.file_name   AS _source_file,
         current_timestamp()   AS _ingested_at
  FROM 'abfss://settlements@insuranceadls<your initials>.dfs.core.windows.net/archive/'
)
FILEFORMAT = CSV
PATTERN = '*/*/*/REPAIR_*.csv'
FORMAT_OPTIONS ('header' = 'true', 'inferSchema' = 'false')
COPY_OPTIONS ('mergeSchema' = 'true');
```

```text
Cell 6: check the row counts.
```

```sql
SELECT 'bank' AS tbl, COUNT(*) AS cnt FROM insurance.bronze.bank_settlement
UNION ALL SELECT 'tpa', COUNT(*) FROM insurance.bronze.tpa_settlement
UNION ALL SELECT 'repair', COUNT(*) FROM insurance.bronze.repair_invoice;
```

| tbl | cnt |
|---|---|
| bank | 25 |
| tpa | 20 |
| repair | 15 |

After each COPY INTO cell, the result shows num_affected_rows: 25 for BANK, 20 for TPA, and 15 for REPAIR.

Run Cell 3 again. The result shows num_affected_rows of 0 because the file was already loaded.

If the check fails with the error DELTA_READ_TABLE_WITHOUT_COLUMNS, the table has not received any data. Confirm the file is listed in Cell 1, run that table’s COPY INTO cell again, and check that num_affected_rows is greater than 0.

### View the data

```sql
SELECT * FROM insurance.bronze.bank_settlement LIMIT 10;

DESCRIBE TABLE insurance.bronze.bank_settlement;
```

All business columns have the type string. Data types are corrected in the Silver layer.

## End of session

```sql
Select **Compute**, select cl-insurance-dev, and select **Terminate** 
```

[Download all five notebooks](https://maktratech.com/project/databricks_notebooks.zip)

## Check yourself

Try to answer each question before you open it.

??? What do the access connector, storage credential and external location each do?
The access connector is the Azure identity that holds the role on the storage account. The storage credential registers it in Unity Catalog. An external location ties a storage path to a credential, so only people granted on that location can read or write there.
???

??? Cluster or serverless?
A cluster is virtual machines you size, billed while they run. Serverless starts in seconds and bills per use. Clusters give control, serverless gives less waiting.
???

??? Why keep Bronze as raw text?
A bad value cannot make the load fail. Bronze stores exactly what arrived plus the source file and load time. Cleaning happens in Silver, so a rule change never needs the files again.
???
