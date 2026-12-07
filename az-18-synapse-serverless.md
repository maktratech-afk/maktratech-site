---
title: Synapse serverless: query Gold with T-SQL
tag: Project
date: 2026-12-07
summary: Create a workspace, a gold_db database and views over the Gold Delta files.
---

## Overview

Azure Synapse serverless SQL pool reads files in ADLS with T-SQL and charges per query for the data scanned. No server runs while it is idle. In this lab, the Gold Delta tables are exposed as SQL views in a database named gold_db. The data stays in ADLS and is not copied.

| Item | Value |
|---|---|
| Workspace | syn-insurance-dev-26 |
| Engine | Built-in serverless SQL pool |
| Database | gold_db |
| Views | gold.dim_date, gold.dim_partner, gold.dim_provider, gold.dim_repair_shop, gold.fact_bank_payment, gold.fact_tpa_settlement, gold.fact_repair_invoice, gold.fact_data_quality_issue |

## Prerequisites
- Databricks Lab Part 4 completed (Gold tables in lakehouse/gold/)

## Step 1: Create the Synapse workspace

1. In the Azure portal, search for **Azure Synapse Analytics** and select **+ Create**.
2. On the **Basics** tab:

- Resource group: rg-insurance-dev

- Managed resource group: rg-syn-insurance-dev-managed

- Workspace name: syn-insurance-dev-26 (must be unique)

- Region: **East US** (if creation fails with SqlServerRegionDoesNotAllowProvisioning, use **East US 2**)

- Data Lake Storage Gen2: **From subscription**, account insuranceadls26, file system: create new synapse

- Assign myself the Storage Blob Data Contributor role: checked

3. On the **Security** tab, enter SQL Server admin login sqladminuser and a password.
4. On the **Networking** tab, set Managed virtual network to **Disable** and check **Allow connections from all IP addresses**.
5. Select **Review + create** > **Create**.

Do not create a dedicated SQL pool or an Apache Spark pool. Both are charged by the hour.

## Step 2: Open Synapse Studio

1. Open the workspace in the Azure portal and select **Open Synapse Studio**.

| Hub | Used for |
|---|---|
| Home | Start page |
| Data | Databases and linked storage |
| Develop | SQL scripts and notebooks |
| Integrate | Pipelines |
| Monitor | Query and pipeline history |
| Manage | SQL pools, linked services, access control |

## Step 3: Test reading a Gold table

1. Select **Develop** > **+** > **SQL script**. Set **Connect to** to **Built-in**.
2. Run:

```sql
SELECT TOP 10 *
FROM OPENROWSET(
    BULK 'https://insuranceadls26.dfs.core.windows.net/lakehouse/gold/dim_partner/',
    FORMAT = 'DELTA'
) AS rows;
```

3. Three rows are returned: BANK, TPA, REPAIR.

## Step 4: Create the database and data source

1. With **Use database** set to master, run:

```sql
CREATE DATABASE gold_db COLLATE Latin1_General_100_BIN2_UTF8;
```

2. Select the refresh icon next to **Use database** and select gold_db.
3. With **Use database** set to gold_db, run:

```sql
CREATE MASTER KEY ENCRYPTION BY PASSWORD = '<strong password>';
GO
CREATE DATABASE SCOPED CREDENTIAL WorkspaceIdentity
WITH IDENTITY = 'Managed Identity';
GO
CREATE EXTERNAL DATA SOURCE gold_lake
WITH (
    LOCATION = 'https://insuranceadls26.dfs.core.windows.net/lakehouse/gold',
    CREDENTIAL = WorkspaceIdentity
);
GO
CREATE SCHEMA gold;
GO
```

4. Test the data source:

```sql
SELECT TOP 10 *
FROM OPENROWSET(BULK 'dim_partner/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
```

| Object | Purpose |
|---|---|
| COLLATE Latin1_General_100_BIN2_UTF8 | Recommended collation for reading text from Parquet and Delta files |
| Database scoped credential (Managed Identity) | Synapse reads storage with the workspace identity, so any user or Power BI connection can query the views |
| External data source gold_lake | Points to the Gold folder, so views use only the table folder name |
| GO | Ends a batch. CREATE SCHEMA and CREATE VIEW must each be the first statement in a batch |

## Step 5: Create the views

With **Use database** set to gold_db, run:

```sql
CREATE OR ALTER VIEW gold.dim_date AS
SELECT * FROM OPENROWSET(BULK 'dim_date/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.dim_partner AS
SELECT * FROM OPENROWSET(BULK 'dim_partner/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.dim_provider AS
SELECT * FROM OPENROWSET(BULK 'dim_provider/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.dim_repair_shop AS
SELECT * FROM OPENROWSET(BULK 'dim_repair_shop/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.fact_bank_payment AS
SELECT * FROM OPENROWSET(BULK 'fact_bank_payment/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.fact_tpa_settlement AS
SELECT * FROM OPENROWSET(BULK 'fact_tpa_settlement/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.fact_repair_invoice AS
SELECT * FROM OPENROWSET(BULK 'fact_repair_invoice/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
CREATE OR ALTER VIEW gold.fact_data_quality_issue AS
SELECT * FROM OPENROWSET(BULK 'fact_data_quality_issue/', DATA_SOURCE = 'gold_lake', FORMAT = 'DELTA') AS r;
GO
```

## Step 6: Verify

```sql
SELECT 'fact_bank_payment' AS view_name, COUNT(*) AS row_count, SUM(amount) AS total_amount FROM gold.fact_bank_payment
UNION ALL
SELECT 'fact_tpa_settlement', COUNT(*), SUM(approved_amount) FROM gold.fact_tpa_settlement
UNION ALL
SELECT 'fact_repair_invoice', COUNT(*), SUM(total_amount) FROM gold.fact_repair_invoice;
```

| view_name | Day 1 and 2 | After Day 3 |
|---|---|---|
| fact_bank_payment | 31 / 50317.27 | 39 / 60419.41 |
| fact_tpa_settlement | 24 / 58418.66 | 31 / 72766.66 |
| fact_repair_invoice | 21 / 52702.97 | 26 / 61277.97 |

The numbers match Databricks. The views read the latest Gold files, so no change is needed in Synapse when Gold is rebuilt. The views are listed under **Data** > **Workspace** > **SQL database** > gold_db > **Views**.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| SqlServerRegionDoesNotAllowProvisioning | The region is not accepting new SQL resources for the subscription. | Create the workspace in East US 2, Central US, or West US 2. |
| CREATE DATABASE SCOPED CREDENTIAL is not supported in master database | The script ran in master. | Set **Use database** to gold_db. |
| 'CREATE SCHEMA' must be the first statement in a query batch | Several statements in one batch. | Separate statements with GO. |
| Invalid object name 'gold.fact_bank_payment' | The query or connection uses master, or the views were created in master. | Use gold_db. List views with SELECT name FROM sys.views. |
| Permission error reading storage | The workspace identity has no role on the storage account. | Assign **Storage Blob Data Reader** on insuranceadls26 to the Synapse workspace managed identity. |
| Error about Delta table features or reader version | A Gold table uses a Delta feature Synapse cannot read, such as deletion vectors. | In Databricks, disable the feature on the table and recreate it. |
## Check yourself

Try to answer each question before you open it.

??? When choose Synapse serverless?
When people need T-SQL over files with no cluster to manage and a pay-per-data-scanned bill.
???

??? Is the data copied into Synapse?
No. The views read the Gold Delta files in place in the lake.
???
