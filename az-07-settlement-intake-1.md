---
title: Settlement intake 1: Azure SQL, linked services and the manifest wait
tag: Project
date: 2026-12-07
summary: Create the finance database, the staging tables, datasets and an Until loop that waits for the partner manifest.
---

![The settlement intake flow](img/az-flow.png)

## Scenario

SecureShield Insurance does not pay claims directly. Outside partners handle the work and send settlement files to SecureShield every night. The files are dropped into ADLS Gen2, and Azure Data Factory loads them into an Azure SQL Database owned by the finance team, where they are reconciled against SecureShield claims.

| File | Sent by | Contents |
|---|---|---|
| `BANK_yyyyMMdd.csv` | Bank | Claim payments that cleared or were returned |
| `TPA_yyyyMMdd.csv` | Third-party administrator | Medical claim settlements (billed and approved amounts) |
| `REPAIR_yyyyMMdd.csv` | Auto repair shops | Repair invoices (labor, parts, total) |
| `SALVAGE_yyyyMMdd.csv` | Unregistered partner | Not part of the agreed feeds; must be quarantined |
| `_MANIFEST_yyyyMMdd.ctl` | Partner gateway | Control file sent last; lists each file and its row count |

The manifest (control) file is part of the file agreement with the partners. It is always uploaded after all data files, so its arrival means the delivery for that night is complete. The pipeline does not start loading until the manifest is present. If it does not arrive within the allowed window, the pipeline fails with a clear error.

Overall flow:

```text
Partners (Bank, TPA, Repair shops)
      |  drop CSV files + manifest every night
      v
ADLS Gen2   settlements/landing/yyyy/MM/dd/
      |  Azure Data Factory waits for the manifest, then loads the files
      v
Azure SQL   staging tables (stg)  ->  finance tables (fin)
```

This part covers everything up to and including the manifest wait loop. Loading the files is covered in Part 2.

## Prerequisites
- Resource group rg-insurance-dev
- ADLS Gen2 storage account from the earlier labs, with a linked service in Data Factory
- Azure Key Vault from the earlier labs, with a Key Vault linked service in Data Factory, and the Data Factory managed identity allowed to read secrets
- Azure Data Factory instance from the earlier labs
- Visual Studio Code or DBVear
- Lab files: BANK_20261011.csv, TPA_20261011.csv, REPAIR_20261011.csv, SALVAGE_20261011.csv, _MANIFEST_20261011.ctl

## Step 1: Create the Azure SQL Database

```text
Sign in to the Azure portal. In the top search bar, type **Azure SQL**  and open **Azure SQL**.
```

```text
In the left menu, under **Azure SQL Database**, select **SQL databases**.
```

```sql
Select **+ Create**, then **SQL database (Free offer)**.
```

```text
On the **Basics**  tab, enter:
```

- 

- 

- 

```text
Under the **Server**  box, select **Create new**. Use the link directly below the Server box, not the one under Resource group.
```

```text
In the **Create SQL Database Server**  panel, enter:
```

- 

- 

- 

- 

- 

```sql
Select **OK**.
```

```text
Under **Behavior when free offer limit reached**, select **Auto-pause the database until next month**.
```

```sql
If **Backup storage redundancy**  is shown, select **Locally-redundant backup storage**.
```

```sql
Select **Next: Networking**  and enter:
```

- 

- 

- 

- 

- 

```text
Leave the **Security**  and **Additional settings**  tabs at their defaults.
```

```sql
Select **Review + create**, then **Create**. Deployment takes 3 to 5 minutes.
```

```text
When the deployment is complete, select **Go to resource**  and confirm the database name.
```

If the search opens a page called **SQL Server databases**, you are on the Azure Arc page for servers outside Azure. Go back and open **SQL databases** under **Azure SQL** instead.

If server creation shows the error **ExternalAdministratorLoginSameAsSqlAdmin**, the authentication method is set to SQL and Microsoft Entra together. Change it to **Use SQL authentication** only.

### Check the server firewall

```text
Open the server sql-insurance-<your initials> (the server, not the database).
```

```text
In the left menu, select **Security**  > **Networking**.
```

```text
On the **Public access**  tab, confirm:
```

- 

- 

- 

```sql
If you changed anything, select **Save**.
```

## Step 2: Connect from Visual Studio Code

```text
In VS Code, open Extensions (Ctrl+Shift+X), search for **SQL Server (mssql)**, and install the extension published by Microsoft.
```

```text
In the Azure portal, open the database and copy the **Server name**  from the **Overview**  page. It has the format sql-insurance-<your initials>.database.windows.net.
```

```text
In VS Code, select the **SQL Server**  icon in the left sidebar, then select **Add Connection**.
```

```text
Enter the connection details:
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
Select **Connect**.
```

```text
Right-click the connection, select **New Query**, and run:
```

```sql
SELECT DB_NAME() AS database_name, @@VERSION AS version;
```

```text
The result shows your database name and the Azure SQL version.
```

If the connection fails with a message that your client IP address is not allowed, open the server > **Security** > **Networking**, select **Add your client IPv4 address**, select **Save**, and connect again.

## Step 3: Create the schemas and tables

The database uses two schemas:

```text
stg (staging): one table per partner, holding the file rows exactly as received
```

```text
fin (finance): the reference claims, the reconciled ledger, and the file audit log
```

| Table | Purpose |
|---|---|
| `stg.bank_settlement` | Rows from the bank file |
| `stg.tpa_settlement` | Rows from the TPA file |
| `stg.repair_invoice` | Rows from the repair file |
| `fin.claims_ref` | Copy of SecureShield claims from Postgres, used for reconciliation |
| `fin.settlement_ledger` | Combined settlements from all partners with the reconciliation result |
| `fin.file_audit` | One row per processed file: rows loaded and status |

Open a new query on the insurance_finance connection and run the script below.

```sql
CREATE SCHEMA stg;
GO
CREATE SCHEMA fin;
GO

CREATE TABLE stg.bank_settlement (
    bank_ref        VARCHAR(30),
    payment_id      INT,
    claim_id        INT,
    amount          DECIMAL(10,2),
    settlement_date DATE,
    status          VARCHAR(20),
    source_file     VARCHAR(200),
    loaded_at       DATETIME2 DEFAULT SYSUTCDATETIME()
);

CREATE TABLE stg.tpa_settlement (
    tpa_ref         VARCHAR(30),
    claim_id        INT,
    provider_name   VARCHAR(100),
    billed_amount   DECIMAL(10,2),
    approved_amount DECIMAL(10,2),
    service_date    DATE,
    source_file     VARCHAR(200),
    loaded_at       DATETIME2 DEFAULT SYSUTCDATETIME()
);

CREATE TABLE stg.repair_invoice (
    invoice_no      VARCHAR(30),
    claim_id        INT,
    shop_name       VARCHAR(100),
    labor_amount    DECIMAL(10,2),
    parts_amount    DECIMAL(10,2),
    total_amount    DECIMAL(10,2),
    invoice_date    DATE,
    source_file     VARCHAR(200),
    loaded_at       DATETIME2 DEFAULT SYSUTCDATETIME()
);

CREATE TABLE fin.claims_ref (
    claim_id      INT PRIMARY KEY,
    claim_amount  DECIMAL(10,2),
    claim_status  VARCHAR(20),
    claim_type    VARCHAR(50)
);

CREATE TABLE fin.settlement_ledger (
    ledger_id      INT IDENTITY PRIMARY KEY,
    source_system  VARCHAR(10),
    external_ref   VARCHAR(30),
    claim_id       INT,
    amount         DECIMAL(10,2),
    txn_date       DATE,
    status         VARCHAR(20),
    recon_status   VARCHAR(20),
    recon_note     VARCHAR(200),
    source_file    VARCHAR(200),
    created_at     DATETIME2 DEFAULT SYSUTCDATETIME(),
    CONSTRAINT uq_ledger UNIQUE (source_system, external_ref)
);

CREATE TABLE fin.file_audit (
    file_name     VARCHAR(200),
    partner       VARCHAR(10),
    rows_loaded   INT,
    status        VARCHAR(20),
    processed_at  DATETIME2 DEFAULT SYSUTCDATETIME()
);
```

Verify the tables:

```sql
SELECT s.name AS schema_name, t.name AS table_name
FROM sys.tables t
JOIN sys.schemas s ON t.schema_id = s.schema_id
ORDER BY 1, 2;
```

The result lists six tables: three in fin and three in stg.

## Step 4: Prepare the storage and upload the partner files

### Create the container and folders

```text
In the Azure portal, open your ADLS Gen2 storage account and select **Containers**.
```

```sql
Select **+ Container**, enter the name settlements, and select **Create**.
```

```text
Open the settlements container. Select **Add Directory**  and create landing.
```

```text
Open landing and create 2026. Inside 2026 create 10, and inside 10 create 11.
```

```text
Go back to the top level of the container and create two more directories: archive and quarantine.
```

The container now has this structure:

```text
settlements/
    landing/2026/10/11/
    archive/
    quarantine/
```

| Folder | Holds |
|---|---|
| `landing/yyyy/MM/dd/` | New files from partners that have not been processed. Partners write only to this folder. |
| `archive/` | Files that were processed successfully |
| `quarantine/` | Files that could not be processed and need review |

### Upload the data files

```text
Open settlements/landing/2026/10/11/.
```

```sql
Select **Upload**  and upload these four files:
```

- 

- 

- 

- 

```text
Do not upload _MANIFEST_20261011.ctl yet. It is uploaded during the test in Step 8.
```

The manifest is a plain text file. Open it in Notepad or VS Code to view it. Each line has a file name and the number of data rows in that file, separated by a pipe:

```text
BANK_20261011.csv|25
TPA_20261011.csv|20
REPAIR_20261011.csv|15
SALVAGE_20261011.csv|5
```

## Step 5: Create the Azure SQL linked service

### Store the SQL password in Key Vault

```text
In the Azure portal, open your Key Vault and select **Objects**  > **Secrets**.
```

```sql
Select **+ Generate/Import**.
```

```text
Name: sql-finance-password
```

```text
Secret value: the sqladmin password from Step 1
```

```sql
Select **Create**.
```

If you receive a "not authorized" message, open the Key Vault > **Access control (IAM)** and assign yourself the **Key Vault Secrets Officer** role, then try again.

### Create the linked service

```text
Open Azure Data Factory Studio and select **Manage**  > **Linked services**  > **+ New**.
```

```text
Search for **Azure SQL Database**  and select **Continue**.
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

- 

- 

- 

```text
Leave the remaining options at their defaults.
```

```sql
Select **Test connection**. The result must be **Connection successful**.
```

```sql
Select **Create**.
```

```text
In the **Linked services**  list, confirm that your ADLS Gen2 linked service from the earlier labs is also present.
```

The Azure SQL Database runs in Azure, so the Azure integration runtime is used. The self-hosted integration runtime is only needed for the Postgres database running on the local machine.

If the test connection fails, check that the Key Vault secret value matches the sqladmin password exactly, and that **Allow Azure services and resources to access this server** is checked on the server.

## Step 6: Create the datasets

All four datasets are parameterized, so the folder, file, or table name is supplied by the pipeline at run time.

| Dataset | Type | Format | Used for |
|---|---|---|---|
| `DS_ADLS_Folder` | ADLS Gen2 | Binary | Listing the files in a folder |
| `DS_ADLS_File_Binary` | ADLS Gen2 | Binary | Checking whether a file exists; moving and deleting files |
| `DS_ADLS_CSV` | ADLS Gen2 | DelimitedText | Reading partner CSV files |
| `DS_AzureSQL_Table` | Azure SQL Database | – | Writing to the staging tables |

Binary datasets are used when the pipeline only needs to work with a file as a whole (check, list, move, delete) without reading its columns. DelimitedText is used when the rows and columns of the file are read.

### DS_ADLS_Folder

```sql
Select **Author**. Next to **Datasets**, select **…**  > **New dataset**.
```

```sql
Select **Azure Data Lake Storage Gen2**  > **Continue**  > **Binary**  > **Continue**.
```

```text
Name: DS_ADLS_Folder. Linked service: your ADLS Gen2 linked service. Leave the file path empty. Select **OK**.
```

```text
On the **Parameters**  tab, select **+ New**  and add folderPath (String).
```

```text
On the **Connection**  tab, set the file path:
```

- 

- 

- 

### DS_ADLS_File_Binary

```sql
Create a new dataset: **Azure Data Lake Storage Gen2**  > **Binary**.
```

```text
Name: DS_ADLS_File_Binary. Linked service: your ADLS Gen2 linked service. Select **OK**.
```

```text
On the **Parameters**  tab, add folderPath (String) and fileName (String).
```

```text
On the **Connection**  tab, set the file path:
```

- 

- 

- 

### DS_ADLS_CSV

```sql
Create a new dataset: **Azure Data Lake Storage Gen2**  > **DelimitedText**.
```

```text
Name: DS_ADLS_CSV. Linked service: your ADLS Gen2 linked service. Check **First row as header**. Import schema: **None**. Select **OK**.
```

```text
On the **Parameters**  tab, add folderPath (String) and fileName (String).
```

```text
On the **Connection**  tab, set the file path:
```

- 

- 

- 

```text
Leave the column delimiter as **Comma (,)**.
```

### DS_AzureSQL_Table

```sql
Create a new dataset: **Azure SQL Database**  > **Continue**.
```

```text
Name: DS_AzureSQL_Table. Linked service: LS_AzureSQL_Finance. Import schema: **None**. Select **OK**.
```

```text
On the **Parameters**  tab, add schemaName (String) and tableName (String).
```

```text
On the **Connection**  tab, check **Edit**  under Table and enter:
```

- 

- 

```sql
Select **Publish all**.
```

## Step 7: Build the manifest wait loop

The pipeline checks for the manifest file, waits, and checks again until the file arrives. If the file does not arrive within the timeout, the pipeline fails with a custom error.

```text
UNTIL_WaitForManifest   (repeat until manifestFound = true, timeout 10 minutes)
    GM_CheckManifest    Get Metadata: does the manifest exist?
    SV_ManifestFound    Set Variable: store true or false
    WAIT_30Sec          Wait: 30 seconds if not found, 1 second if found
        |
        on failure
        v
FAIL_NoPartnerFiles     Fail: "Partner files not received for <date>"
```

### 

### Create the pipeline

```text
In **Author**, next to **Pipelines**, select **…**  > **New pipeline**.
```

```text
Name: PL_Settlement_Intake
```

```sql
Select an empty area of the canvas. On the **Parameters**  tab, select **+ New**: Name runDate, Type **String**, Default value 2026-10-11.
```

```text
On the **Variables**  tab, select **+ New**: Name manifestFound, Type **Boolean**, Default value false.
```

The default value must be lowercase false. A value of False fails validation with the message "Variable value should be a valid boolean".

### Add the Until activity

```text
From **Iteration & conditionals**, drag **Until**  onto the canvas.
```

```text
Name: UNTIL_WaitForManifest
```

```text
On the **Settings**  tab:
```

- 

- 

```sql
Select the pencil icon on the Until activity to open its inner canvas.
```

### Add the activities inside the Until

**Get Metadata**

```text
From **General**, drag **Get Metadata**  onto the inner canvas. Name: GM_CheckManifest
```

```text
On the **Settings**  tab, select Dataset DS_ADLS_File_Binary and set the dataset properties:
```

- 

- 

```text
Under **Field list**, select **+ New**  and choose **Exists**.
```

With runDate set to 2026-10-11, the expressions resolve to:

| Property | Resolved value |
|---|---|
| folderPath | `landing/2026/10/11` |
| fileName | `_MANIFEST_20261011.ctl` |

With **Exists** in the field list, the activity returns true or false instead of failing when the file is missing.

**Set Variable**

```text
From **General**, drag **Set Variable**  onto the inner canvas. Name: SV_ManifestFound
```

```text
Connect GM_CheckManifest to SV_ManifestFound with the **On success**  (green) arrow.
```

```text
On the **Settings**  tab:
```

- 

- 

**Wait**

```text
From **General**, drag **Wait**  onto the inner canvas. Name: WAIT_30Sec
```

```text
Connect SV_ManifestFound to WAIT_30Sec with the **On success**  arrow.
```

```text
On the **Settings**  tab, set **Wait time in seconds**  using dynamic content: @if(variables('manifestFound'), 1, 30)
```

```sql
Select PL_Settlement_Intake in the breadcrumb at the top of the canvas to return to the main pipeline.
```

### Add the Fail activity

```text
From **General**, drag **Fail**  onto the main canvas. Name: FAIL_NoPartnerFiles
```

```text
Connect UNTIL_WaitForManifest to FAIL_NoPartnerFiles with the **On failure**  (red) arrow.
```

```text
On the **Settings**  tab:
```

- 

- 

```sql
Select **Validate**. Fix any errors shown, then select **Publish all**.
```

## Step 8: Test the pipeline

### Viewing activity output

```text
After starting a debug run, select an empty area of the canvas and open the **Output**  tab at the bottom.
```

```text
Each pass of the loop adds a new set of rows for GM_CheckManifest, SV_ManifestFound, and WAIT_30Sec.
```

```text
Hover over a GM_CheckManifest row and select the **Output**  icon to see the result, for example "exists": false.
```

```sql
Select the refresh icon if the list does not update.
```

### Test 1: Manifest arrives late

```text
Confirm that _MANIFEST_20261011.ctl is not in settlements/landing/2026/10/11/.
```

```sql
Select **Debug**  and keep runDate as 2026-10-11.
```

```text
In the **Output**  tab, confirm that the loop runs and GM_CheckManifest returns "exists": false.
```

```text
After one or two passes, upload _MANIFEST_20261011.ctl to settlements/landing/2026/10/11/.
```

```text
On the next pass, GM_CheckManifest returns "exists": true, and UNTIL_WaitForManifest completes with status **Succeeded**.
```

### Test 2: Manifest never arrives

```text
Change the Until timeout to 0.00:02:00.
```

```sql
Select **Debug**  and set runDate to 2026-10-12.
```

```text
After two minutes, UNTIL_WaitForManifest fails on timeout and FAIL_NoPartnerFiles runs.
```

```text
Open the error on the failed run and confirm the message reads Partner files not received for 2026-10-12 with error code NO_MANIFEST.
```

```text
Change the Until timeout back to 0.00:10:00 and select **Publish all**.
```

## Appendix: Partner file layouts

| File | Columns |
|---|---|
| `BANK_yyyyMMdd.csv` | `bank_ref, payment_id, claim_id, amount, settlement_date, status (CLEARED or RETURNED)` |
| `TPA_yyyyMMdd.csv` | `tpa_ref, claim_id, provider_name, billed_amount, approved_amount, service_date` |
| `REPAIR_yyyyMMdd.csv` | `invoice_no, claim_id, shop_name, labor_amount, parts_amount, total_amount, invoice_date` |
| `SALVAGE_yyyyMMdd.csv` | `salvage_id, claim_id, description, recovery_amount` |
| `_MANIFEST_yyyyMMdd.ctl` | One line per file: file_name/row_count |

All CSV files have a header row, use a comma as the delimiter, and use the yyyy-MM-dd date format.
## Check yourself

Try to answer each question before you open it.

??? Why use a manifest file and an Until loop instead of a fixed wait?
A fixed wait either wastes time or starts too early. The Until loop checks for the manifest every few minutes up to a limit, starts as soon as it arrives, and fails with a clear message when it never does.
???

??? Why is a quarantine folder better than deleting a file from an unknown partner?
The file may be a real new partner or a mistake. Keeping it lets someone review it, and nothing unknown is silently loaded into reports.
???

??? What does an Azure SQL linked service need that a storage linked service does not?
A server name, database and credentials, or a managed identity. The best practice is to keep the password in Key Vault and let the linked service read it from there.
???
