---
title: Settlement intake 2: loop, route by partner, quarantine and reconcile
tag: Project
date: 2026-12-07
summary: Get Metadata, Filter, ForEach, a child pipeline, Switch routing, quarantine, and a reconciliation stored procedure.
---

![Parent pipeline](img/az-pl-parent.png)

## Overview

In Part 1, the pipeline PL_Settlement_Intake was built to wait for the partner manifest file. In this part, the pipeline continues after the manifest arrives:

| Stage | What happens | Activities |
|---|---|---|
| List files | Read the list of files in the landing folder and keep only the CSV files | Get Metadata, Filter |
| Process each file | Loop through the files and call a child pipeline for each one | ForEach, Execute Pipeline |
| Route by partner | Load BANK, TPA, and REPAIR files into their staging tables. Move any other file to quarantine. | Switch, Copy data, Delete |
| Run summary | Build a list and a one-line summary of the files processed | Append Variable, Set Variable |
| Reference claims | Copy SecureShield claims from Postgres to Azure SQL | Copy data |
| Reconcile | Compare partner data with claims, write the ledger and the file audit | Stored procedure |

Parent pipeline PL_Settlement_Intake at the end of this part:

```text
UNTIL_WaitForManifest  --on failure-->  FAIL_NoPartnerFiles
  -> GM_ListFiles
  -> FILTER_CsvFiles
  -> FOREACH_File
        EXEC_ProcessFile -> AV_ProcessedFile
  -> SV_RunSummary
  -> COPY_ClaimsRef
  -> SP_Reconcile
```

Child pipeline PL_Settlement_Intake_File:

```text
SWITCH_Partner
  BANK     -> COPY_Bank
  TPA      -> COPY_Tpa
  REPAIR   -> COPY_Repair
  Default  -> COPY_ToQuarantine -> DEL_FromLanding
```

## Prerequisites
- Part 1 completed: Azure SQL Database, tables, linked services, datasets, and the manifest wait loop
- All five lab files in settlements/landing/2026/10/11/, including _MANIFEST_20261011.ctl
- Postgres database insurance_oltp running on the local machine, with the self-hosted integration runtime showing **Running** 
- The PostgreSQL linked service and a PostgreSQL dataset from the earlier ingestion lab

## Step 1: List the files and keep only the CSV files

The landing folder contains four CSV files and the manifest. Only the CSV files are processed.

### Get Metadata

```text
Open PL_Settlement_Intake.
```

```text
From **General**, drag **Get Metadata**  onto the canvas to the right of UNTIL_WaitForManifest. Name: GM_ListFiles
```

```text
Connect UNTIL_WaitForManifest to GM_ListFiles with the **On success**  (green) arrow.
```

```text
On the **Settings**  tab:
```

- 

- 

- 

### Filter

```text
From **Iteration & conditionals**, drag **Filter**  to the right of GM_ListFiles. Name: FILTER_CsvFiles
```

```text
Connect GM_ListFiles to FILTER_CsvFiles with the **On success**  arrow.
```

```text
On the **Settings**  tab:
```

- 

- 

Expected output of FILTER_CsvFiles when debugged:

```json
{
    "ItemsCount": 5,
    "FilteredItemsCount": 4,
    "Value": [
        { "name": "BANK_20261011.csv",    "type": "File" },
        { "name": "REPAIR_20261011.csv",  "type": "File" },
        { "name": "SALVAGE_20261011.csv", "type": "File" },
        { "name": "TPA_20261011.csv",     "type": "File" }
    ]
}
```

## Step 2: Create the child pipeline and the ForEach loop

Each file is processed by a separate child pipeline. The parent pipeline loops through the file list and calls the child once per file, passing the file name and folder.

### Create the child pipeline

```text
In **Author**, next to **Pipelines**, select **…**  > **New pipeline**. Name: PL_Settlement_Intake_File
```

```sql
Select an empty area of the canvas. On the **Parameters**  tab, add:
```

- 

- 

```text
Drag a **Wait**  activity onto the canvas. Name: WAIT_Placeholder. Wait time: 1 second. This activity is replaced in Step 3.
```

### Add the ForEach to the parent pipeline

```text
Open PL_Settlement_Intake.
```

```text
From **Iteration & conditionals**, drag **ForEach**  to the right of FILTER_CsvFiles. Name: FOREACH_File
```

```text
Connect FILTER_CsvFiles to FOREACH_File with the **On success**  arrow.
```

```text
On the **Settings**  tab:
```

- 

- 

```sql
Select the pencil icon on FOREACH_File to open its inner canvas.
```

The Items value must end with .Value. The Filter output is an object; the list of files is in its Value property. Without .Value, the ForEach fails immediately.

### Add Execute Pipeline inside the ForEach

```text
From **General**, drag **Execute Pipeline**  onto the inner canvas. Name: EXEC_ProcessFile
```

```text
On the **Settings**  tab:
```

- 

- 

- 

- 

```sql
Select PL_Settlement_Intake in the breadcrumb to return to the main canvas.
```

```sql
Select **Debug**. In the **Output**  tab, confirm that EXEC_ProcessFile runs four times, and that the **Input**  of each run shows a different fileName.
```

## Step 3: Route each file by partner with Switch

The child pipeline reads the first part of the file name (the text before the underscore) and runs the matching case. Files that do not match any case run the Default case.

| File | Switch value | Case | Action |
|---|---|---|---|
| `BANK_20261011.csv` | `BANK` | BANK | Load to stg.bank_settlement |
| `TPA_20261011.csv` | `TPA` | TPA | Load to stg.tpa_settlement |
| `REPAIR_20261011.csv` | `REPAIR` | REPAIR | Load to stg.repair_invoice |
| `SALVAGE_20261011.csv` | `SALVAGE` | Default | Move to quarantine |

### Add the Switch

```text
Open PL_Settlement_Intake_File and delete WAIT_Placeholder.
```

```text
From **Iteration & conditionals**, drag **Switch**  onto the canvas. Name: SWITCH_Partner
```

```text
On the **Activities**  tab, set Expression: @split(pipeline().parameters.fileName, '_')[0]
```

```sql
Select **+ Add case**  three times and enter the case values BANK, TPA, and REPAIR.
```

### BANK case

```sql
Select the pencil icon on the **BANK**  case.
```

```text
From **Move & transform**, drag **Copy data**  onto the canvas. Name: COPY_Bank
```

```text
On the **Source**  tab:
```

- 

- 

- 

- 

```text
On the **Sink**  tab:
```

- 

- 

- 

- 

```text
Leave the **Mapping**  tab empty. The CSV column headers match the table column names.
```

The pre-copy script removes rows from an earlier run of the same file before loading, so running the pipeline again does not create duplicate rows.

### TPA and REPAIR cases

```text
In the BANK case, right-click COPY_Bank and select **Copy**.
```

```text
Open the **TPA**  case, right-click the canvas, and select **Paste**. Repeat for the **REPAIR**  case.
```

```sql
Update the pasted activities as shown below. All other settings stay the same as COPY_Bank.
```

| Setting | TPA case | REPAIR case |
|---|---|---|
| Name | `COPY_Tpa` | `COPY_Repair` |
| Sink tableName | `tpa_settlement` | `repair_invoice` |
| Pre-copy script | `DELETE FROM stg.tpa_settlement WHERE source_file = '@{pipeline().parameters.fileName}'` | `DELETE FROM stg.repair_invoice WHERE source_file = '@{pipeline().parameters.fileName}'` |

## Step 4: Default case (quarantine)

Files from unknown partners are not loaded. They are moved to the quarantine folder for review. A move is done with a Copy followed by a Delete. Binary datasets are used because the file contents are not read.

```sql
Select the pencil icon on the **Default**  case.
```

```text
Drag **Copy data**  onto the canvas. Name: COPY_ToQuarantine
```

- 

- 

```text
From **General**, drag **Delete**  onto the canvas. Name: DEL_FromLanding
```

- 

- 

- 

```sql
Select **Publish all**.
```

For landing/2026/10/11, the quarantine path resolves to quarantine/2026/10/11.

## Step 5: Collect the processed files

Append Variable adds one item to an array variable on each pass of the loop. After the loop, the list is joined into a one-line summary.

### Append Variable inside the ForEach

```text
Open PL_Settlement_Intake and select the pencil icon on FOREACH_File.
```

```text
From **General**, drag **Append Variable**  onto the inner canvas, to the right of EXEC_ProcessFile. Name: AV_ProcessedFile
```

```text
Connect EXEC_ProcessFile to AV_ProcessedFile with the **On success**  arrow.
```

```text
On the **Settings**  tab, select **+ New**  next to Name. Name: processedFiles, Type: **Array**. Select **OK**.
```

```text
Value: **Add dynamic content**  @item().name
```

```text
Return to the main canvas.
```

The variable belongs to the parent pipeline, so Append Variable is placed in the parent ForEach, not in the child pipeline.

### Run summary

```text
From **General**, drag **Set Variable**  to the right of FOREACH_File. Name: SV_RunSummary
```

```text
Connect FOREACH_File to SV_RunSummary with the **On success**  arrow.
```

```text
On the **Settings**  tab, select **+ New**  next to Name. Name: runSummary, Type: **String**. Select **OK**.
```

```text
Value:
```

```text
@concat('Files processed: ', join(variables('processedFiles'), ', '))
```

Expected output of SV_RunSummary:

```json
{
    "name": "runSummary",
    "value": "Files processed: BANK_20261011.csv, REPAIR_20261011.csv, SALVAGE_20261011.csv, TPA_20261011.csv"
}
```

## Step 6: Copy the claims from Postgres

Reconciliation compares partner data with SecureShield claims, so the claims are copied from Postgres to fin.claims_ref in Azure SQL. The table is fully reloaded on every run.

```text
In pgAdmin or psql, connect to insurance_oltp and confirm the columns:
```

```sql
SELECT claim_id, claim_amount, claim_status, claim_type FROM claims LIMIT 5;
```

```text
In PL_Settlement_Intake, drag **Copy data**  to the right of SV_RunSummary. Name: COPY_ClaimsRef
```

```text
Connect SV_RunSummary to COPY_ClaimsRef with the **On success**  arrow.
```

```text
On the **Source**  tab:
```

- 

- 

- 

```text
On the **Sink**  tab:
```

- 

- 

- 

- 

## Step 7: Reconcile with a stored procedure

The stored procedure receives the list of files processed in the run. For each partner row it checks the claim and the amounts, writes the result to fin.settlement_ledger, and writes one row per file to fin.file_audit.

| Result | Meaning |
|---|---|
| MATCHED | Claim exists and the amount is within the claim amount |
| NO_CLAIM | The claim ID does not exist in SecureShield claims |
| DUPLICATE | The same reference was received more than once |
| RETURNED | The bank returned the payment |
| INVALID | The amounts in the row are inconsistent (approved more than billed, or total not equal to labor plus parts) |
| OVER_LIMIT | The partner amount is more than the claim amount |

### Create the procedure

Run the script below on the insurance_finance connection in VS Code. The first statement removes the unique constraint on the ledger so duplicate rows can be stored and flagged.

```sql
ALTER TABLE fin.settlement_ledger DROP CONSTRAINT uq_ledger;
GO

CREATE OR ALTER PROCEDURE fin.usp_reconcile_settlements
@file_list VARCHAR(MAX)
AS
BEGIN
SET NOCOUNT ON;

DECLARE @files TABLE (file_name VARCHAR(200) PRIMARY KEY, partner VARCHAR(50));
INSERT INTO @files (file_name, partner)
SELECT DISTINCT f.name,
CASE WHEN CHARINDEX('_', f.name) > 0
THEN LEFT(f.name, CHARINDEX('_', f.name) - 1) ELSE f.name END
FROM STRING_SPLIT(@file_list, ',') s
CROSS APPLY (SELECT LTRIM(RTRIM(s.value)) AS name) f
WHERE f.name <> '';

DELETE FROM fin.settlement_ledger WHERE source_file IN (SELECT file_name FROM @files);
DELETE FROM fin.file_audit        WHERE file_name   IN (SELECT file_name FROM @files);

-- BANK
INSERT INTO fin.settlement_ledger
(source_system, external_ref, claim_id, amount, txn_date, status, recon_status, recon_note, source_file)
SELECT 'BANK', b.bank_ref, b.claim_id, b.amount, b.settlement_date, b.status,
CASE WHEN b.rn > 1                  THEN 'DUPLICATE'
WHEN c.claim_id IS NULL        THEN 'NO_CLAIM'
WHEN b.status = 'RETURNED'     THEN 'RETURNED'
WHEN b.amount > c.claim_amount THEN 'OVER_LIMIT'
ELSE 'MATCHED' END,
CASE WHEN b.rn > 1                  THEN 'Same bank_ref received more than once'
WHEN c.claim_id IS NULL        THEN 'Claim not found in SecureShield claims'
WHEN b.status = 'RETURNED'     THEN 'Payment returned by bank'
WHEN b.amount > c.claim_amount THEN 'Paid amount is more than claim amount'
END,
b.source_file
FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY bank_ref ORDER BY loaded_at) AS rn
    FROM stg.bank_settlement
    WHERE source_file IN (SELECT file_name FROM @files)) b
LEFT JOIN fin.claims_ref c ON c.claim_id = b.claim_id;

-- TPA
INSERT INTO fin.settlement_ledger
(source_system, external_ref, claim_id, amount, txn_date, status, recon_status, recon_note, source_file)
SELECT 'TPA', t.tpa_ref, t.claim_id, t.approved_amount, t.service_date, 'SETTLED',
CASE WHEN t.rn > 1                            THEN 'DUPLICATE'
WHEN c.claim_id IS NULL                  THEN 'NO_CLAIM'
WHEN t.approved_amount > t.billed_amount THEN 'INVALID'
WHEN t.approved_amount > c.claim_amount  THEN 'OVER_LIMIT'
ELSE 'MATCHED' END,
CASE WHEN t.rn > 1                            THEN 'Same tpa_ref received more than once'
WHEN c.claim_id IS NULL                  THEN 'Claim not found in SecureShield claims'
WHEN t.approved_amount > t.billed_amount THEN 'Approved amount is more than billed amount'
WHEN t.approved_amount > c.claim_amount  THEN 'Approved amount is more than claim amount'
END,
t.source_file
FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY tpa_ref ORDER BY loaded_at) AS rn
    FROM stg.tpa_settlement
    WHERE source_file IN (SELECT file_name FROM @files)) t
LEFT JOIN fin.claims_ref c ON c.claim_id = t.claim_id;

-- REPAIR
INSERT INTO fin.settlement_ledger
(source_system, external_ref, claim_id, amount, txn_date, status, recon_status, recon_note, source_file)
SELECT 'REPAIR', r.invoice_no, r.claim_id, r.total_amount, r.invoice_date, 'INVOICED',
CASE WHEN r.rn > 1                                          THEN 'DUPLICATE'
WHEN c.claim_id IS NULL                                THEN 'NO_CLAIM'
WHEN r.total_amount <> r.labor_amount + r.parts_amount THEN 'INVALID'
WHEN r.total_amount > c.claim_amount                   THEN 'OVER_LIMIT'
ELSE 'MATCHED' END,
CASE WHEN r.rn > 1                                          THEN 'Same invoice_no received more than once'
WHEN c.claim_id IS NULL                                THEN 'Claim not found in SecureShield claims'
WHEN r.total_amount <> r.labor_amount + r.parts_amount THEN 'Total does not equal labor + parts'
WHEN r.total_amount > c.claim_amount                   THEN 'Invoice total is more than claim amount'
END,
r.source_file
FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY invoice_no ORDER BY loaded_at) AS rn
    FROM stg.repair_invoice
    WHERE source_file IN (SELECT file_name FROM @files)) r
LEFT JOIN fin.claims_ref c ON c.claim_id = r.claim_id;

-- File audit
INSERT INTO fin.file_audit (file_name, partner, rows_loaded, status)
SELECT f.file_name, LEFT(f.partner, 10),
CASE f.partner
WHEN 'BANK'   THEN (SELECT COUNT(*) FROM stg.bank_settlement WHERE source_file = f.file_name)
WHEN 'TPA'    THEN (SELECT COUNT(*) FROM stg.tpa_settlement  WHERE source_file = f.file_name)
WHEN 'REPAIR' THEN (SELECT COUNT(*) FROM stg.repair_invoice  WHERE source_file = f.file_name)
ELSE 0 END,
CASE WHEN f.partner IN ('BANK', 'TPA', 'REPAIR') THEN 'LOADED' ELSE 'QUARANTINED' END
FROM @files f;
END;
GO
```

### Add the Stored procedure activity

```text
In PL_Settlement_Intake, from **General**, drag **Stored procedure**  to the right of COPY_ClaimsRef. Name: SP_Reconcile
```

```text
Connect COPY_ClaimsRef to SP_Reconcile with the **On success**  arrow.
```

```text
On the **Settings**  tab:
```

- 

- 

- 

- 

```sql
Select **Validate**, then **Publish all**.
```

## Step 8: Test the pipeline

### Prepare the landing folder

Confirm that settlements/landing/2026/10/11/ contains all five files. The Default case moves SALVAGE_20261011.csv to quarantine on every run, so upload it to the landing folder again before each new run.

### Run

```text
Open PL_Settlement_Intake and select **Debug**. Keep runDate as 2026-10-11.
```

```text
Wait for the pipeline status to show **Succeeded**. Copy activities can take 30 to 60 seconds each.
```

### Verify

Staging row counts:

```sql
SELECT 'bank' AS tbl, COUNT(*) AS cnt FROM stg.bank_settlement
UNION ALL SELECT 'tpa', COUNT(*) FROM stg.tpa_settlement
UNION ALL SELECT 'repair', COUNT(*) FROM stg.repair_invoice;
```

Expected: bank 25, tpa 20, repair 15.

Claims copied from Postgres (the count must match SELECT COUNT(*) FROM claims; in Postgres):

```sql
SELECT COUNT(*) FROM fin.claims_ref;
```

File audit:

```sql
SELECT file_name, partner, rows_loaded, status FROM fin.file_audit ORDER BY file_name;
```

| file_name | partner | rows_loaded | status |
|---|---|---|---|
| BANK_20261011.csv | BANK | 25 | LOADED |
| REPAIR_20261011.csv | REPAIR | 15 | LOADED |
| SALVAGE_20261011.csv | SALVAGE | 0 | QUARANTINED |
| TPA_20261011.csv | TPA | 20 | LOADED |

Reconciliation summary:

```sql
SELECT source_system, recon_status, COUNT(*) AS cnt
FROM fin.settlement_ledger
GROUP BY source_system, recon_status
ORDER BY source_system, recon_status;
```

```text
BANK: 1 DUPLICATE, 1 NO_CLAIM (claim 9999), RETURNED rows for returned payments
```

```text
TPA: 1 NO_CLAIM (claim 8888), 1 INVALID (approved more than billed)
```

```text
REPAIR: 1 INVALID (total not equal to labor plus parts)
```

```text
Remaining rows show MATCHED or OVER_LIMIT, depending on the claim amounts in your Postgres data
```

Rows that need attention:

```sql
SELECT source_system, external_ref, claim_id, amount, recon_status, recon_note
FROM fin.settlement_ledger
WHERE recon_status <> 'MATCHED'
ORDER BY source_system, recon_status;
```

Storage:

```text
quarantine/2026/10/11/ contains SALVAGE_20261011.csv
```

```text
landing/2026/10/11/ contains BANK, TPA, and REPAIR CSV files and the manifest
```
![The child pipeline that routes one file by partner](img/az-pl-child.png)

## Check yourself

Try to answer each question before you open it.

??? Why call a child pipeline from the ForEach and not put everything inside it?
A child pipeline keeps each file isolated, can be tested alone, can be reused and keeps the canvas readable.
???

??? Why does the Switch have a Default case?
Anything not BANK, TPA or REPAIR falls into Default and is moved to quarantine. Without it an unknown file would fail the run or be ignored with no trace.
???

??? What does Append Variable do here?
It adds one entry per processed file to an array variable. After the loop a Set Variable activity turns the array into a one-line run summary.
???
