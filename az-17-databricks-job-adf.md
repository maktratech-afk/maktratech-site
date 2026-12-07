---
title: Databricks 5: one job, called from Data Factory
tag: Project
date: 2026-12-07
summary: Create the job and call it from the nightly pipeline.
---

## Overview

A Databricks job runs the four notebooks in order. Data Factory starts the job at the end of PL_Settlement_Intake, after the partner files are archived. One nightly run then covers the whole project.

```text
Data Factory: PL_Settlement_Intake
  ... -> COPY_ToArchive -> DEL_Landing -> DBX_RunLakehouseJob
                                               |
Databricks: job_settlement_lakehouse           v
  bronze -> silver -> silver_tests -> gold
```

## Prerequisites
- Databricks Lab Parts 1 to 4 completed
- ADF Lab Parts 1 to 5 completed
- Lab files Lab_Files_Settlement_20261013.zip

## Step 1: Create the Databricks job

```text
In Databricks, select **Jobs & Pipelines**  > **Create**  > **Job**.
```

```text
Rename the job to job_settlement_lakehouse.
```

```text
Task 1:
```

- 

- 

- 

- 

```sql
Select **+ Add task**  > **Notebook**. Task 2:
```

- 

- 

- 

```text
Task 3:
```

- 

- 

- 

```text
Task 4:
```

- 

- 

- 

```text
In the job details panel, select **Job notifications**  > **Add notification**, enter your email, and select **Failure**.
```

```text
Leave the trigger empty. Data Factory starts the job.
```

```sql
Select **Run now**. Open the run and confirm the four tasks complete in order.
```

A task starts only when the task it depends on succeeds. If silver_tests fails, gold does not run.

## Step 2: Give Data Factory access to Databricks

```text
In the Azure portal, open the Databricks workspace resource dbw-insurance-dev.
```

```sql
Select **Access control (IAM)**  > **+ Add**  > **Add role assignment**.
```

```text
Role: **Contributor**. Select **Next**.
```

```text
Assign access to: **Managed identity**. Select **+ Select members**  > **Data factory (V2)**  > your data factory > **Select**.
```

```sql
Select **Review + assign**  twice.
```

## Step 3: Create the Azure Databricks linked service

```text
In Data Factory, select **Manage**  > **Linked services**  > **+ New**  > **Compute**  tab > **Azure Databricks**  > **Continue**.
```

```text
Enter:
```

- 

- 

- 

- 

- 

```sql
Select **Test connection**. If it fails with an authorization error, wait two minutes and test again.
```

```sql
Select **Create**, then **Save all**  and **Publish**.
```

The cluster selection completes the form. The Job activity uses the compute defined in the Databricks job.

## Step 4: Add the job to the pipeline

```text
Open PL_Settlement_Intake. Confirm the breadcrumb shows only PL_Settlement_Intake.
```

```text
From **Databricks**, drag **Job**  to the right of DEL_Landing. Name: DBX_RunLakehouseJob.
```

```text
On the **General**  tab, set Retry to 1 and Retry interval to 120.
```

```text
Connect DEL_Landing to DBX_RunLakehouseJob with the **On success**  arrow.
```

```text
On the **Settings**  tab, select linked service LS_Databricks and job job_settlement_lakehouse.
```

```sql
Select **Validate**, **Save all**, and **Publish**.
```

## Step 5: End-to-end test with Day 3

The Day 3 files are mostly clean, with three problems and one status update: payment BNK202610120001, cleared on Day 2, is returned on Day 3.

```text
Unzip Lab_Files_Settlement_20261013.zip.
```

```sql
Create the folder settlements/landing/2026/10/13/ and upload the four files.
```

```text
Open PL_Settlement_Intake, select **Debug**, set runDate to 2026-10-13, and select **OK**.
```

```text
Wait until all activities succeed, including DBX_RunLakehouseJob.
```

```text
In Databricks, select **Jobs & Pipelines**  > job_settlement_lakehouse > **Runs**  and open the new run started by Data Factory.
```

### Expected results after Day 3

| Table | After Day 1 and 2 | After Day 3 |
|---|---|---|
| Silver BANK rows / valid | 37 / 31 | 46 / 39 |
| Silver TPA rows / valid | 29 / 24 | 37 / 31 |
| Silver REPAIR rows / valid | 23 / 21 | 29 / 26 |
| `fact_bank_payment amount` | 50317.27 | 60419.41 |
| `fact_tpa_settlement approved amount` | 58418.66 | 72766.66 |
| `fact_repair_invoice total amount` | 52702.97 | 61277.97 |

```text
%sql
SELECT bank_ref, status, file_date, record_versions
FROM insurance.silver.bank_settlement WHERE bank_ref = 'BNK202610120001';
```

Returns RETURNED, 2026-10-13, and 2 versions.

| Day 3 issue | Record | Code |
|---|---|---|
| Blank claim ID | `BNK202610130008` | `MISSING_CLAIM_ID` |
| Approved more than billed | `TPA202610130006` | `APPROVED_MORE_THAN_BILLED` |
| Total not equal to labor plus parts | `INV-20261013-006` | `TOTAL_MISMATCH` |

## Step 6: Monitor and repair a failed run

```text
In **Jobs & Pipelines**  > job_settlement_lakehouse > **Runs**, open a run to see the task graph and the duration of each task.
```

```sql
If a task fails, open it to read the error. After fixing the cause, select **Repair run**. Only the failed task and the tasks after it run again.
```
## Check yourself

Try to answer each question before you open it.

??? Why run Databricks from Data Factory and not on its own schedule?
One trigger, one monitor and one alert cover ingestion and transformation. A separate schedule could start before the files are archived.
???

??? What does repairing a job run do?
It reruns only the failed tasks and keeps earlier results, so you fix the cause and continue.
???
