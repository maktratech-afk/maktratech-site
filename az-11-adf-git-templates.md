---
title: Settlement intake extra: Git and pipeline templates
tag: Project
date: 2026-12-07
summary: Connect Data Factory to GitHub, publish, and save the pipeline as a reusable template.
---

## Overview

This part connects the data factory to a GitHub repository, saves the settlement pipeline as a reusable template, and completes the pipeline with two final stages.

| Stage | What happens | Activities / feature |
|---|---|---|
| Source control | Store all factory resources in GitHub with version history | Git configuration |
| Templates | Package the pipeline so it can be imported into another factory | Save as template, Pipeline from template |
| Outbound control file | Write a _PROCESSED file listing each file, rows loaded, and status | Copy data (Azure SQL to ADLS) |
| Archive | Move processed files from landing to archive | Copy data, Delete |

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
  -> COPY_ProcessedFile
  -> COPY_ToArchive
  -> DEL_Landing
```

## Prerequisites
- Parts 1 and 2 completed, with a successful run of PL_Settlement_Intake up to SP_Reconcile
- A GitHub account

## Step 1: Create a GitHub repository

```text
Sign in to github.com.
```

```sql
Select **+**  (top right) > **New repository**.
```

```text
Enter:
```

- 

- 

- 

```sql
Select **Create repository**.
```

The README file creates the first commit, so the main branch exists before the factory is connected.

## Step 2: Connect the data factory to GitHub

```text
In Data Factory Studio, select **Manage**  > **Git configuration**  > **Configure**.
```

```text
Repository type: **GitHub** 
```

```text
GitHub repository owner: your GitHub user name
```

```sql
Select **Continue**. In the GitHub window that opens, select **Authorize AzureDataFactory**. Allow pop-ups in the browser if the window does not open.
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

```sql
Select **Apply**. If prompted for a working branch, select main.
```

| Setting | Purpose |
|---|---|
| Collaboration branch (main) | Holds the agreed version of all factory resources. Publishing is done from this branch. |
| Publish branch (adf_publish) | Created by Data Factory. Holds the ARM templates generated on each publish. |
| Import existing resources | Copies the existing pipelines, datasets, linked services, and integration runtimes into the repository |

After the factory is connected, the top bar shows the GitHub icon and the branch name, and the buttons change to **Save all** and **Publish**.

| Button | Effect |
|---|---|
| Save all | Commits the changes to the working branch in GitHub |
| Publish | Deploys the collaboration branch to the live factory and updates adf_publish |

## Step 3: Verify the repository and publish

```text
Refresh the repository on GitHub. Confirm these folders exist:
```

- 

- 

- 

- 

- 

```sql
If the folders are missing, open **Manage**  > **Git configuration**, select **Import resources**, choose main, and select **OK**.
```

```text
In Data Factory Studio, select **Publish**, review the list of changes, and select **OK**.
```

```text
On GitHub, open the branch list. Confirm there are two branches: main and adf_publish.
```

```text
Open the adf_publish branch and confirm it contains the ARM template files.
```

Linked service files in the repository do not contain passwords or keys. Credentials stored in Key Vault remain in Key Vault.

## Step 4: Save the pipeline as a template

```text
Open PL_Settlement_Intake.
```

```text
In the canvas toolbar, select **Save as template**.
```

```text
Template name: PL_Settlement_Intake_Template. Enter a description if required.
```

```text
Review the list of dependent resources: the child pipeline, the datasets, and the linked services.
```

```sql
Select **Save template**.
```

```text
On GitHub, open templates/PL_Settlement_Intake_Template/ and confirm it contains PL_Settlement_Intake_Template.json and manifest.json.
```

The template also appears under **Templates** in the Factory Resources pane.

### Package the template for sharing

```text
On GitHub, open each of the two files in templates/PL_Settlement_Intake_Template/ and select **Download raw file**.
```

```sql
Select both downloaded files, right-click, and select **Send to**  > **Compressed (zipped) folder**.
```

```text
Name the archive PL_Settlement_Intake_Template.zip.
```

## Step 5: Import the template into another factory

The target factory must already have the Azure resources from Parts 1 and 2 (Azure SQL Database with tables and the stored procedure, the settlements container, the Key Vault secret) and its own linked services for ADLS Gen2, Azure SQL, Key Vault, and PostgreSQL.

```text
In the target factory, select **Author**. Next to **Pipelines**, select **+**  > **Pipeline from template**.
```

```text
In the template gallery, select **Use local template**.
```

```sql
Select PL_Settlement_Intake_Template.zip.
```

```text
For each linked service listed, select the matching linked service in the target factory, or select **+ New**  to create one.
```

```sql
Select **Use this template**. The pipelines PL_Settlement_Intake and PL_Settlement_Intake_File and their datasets are created.
```

```sql
Select **Publish all**  (or **Save all**  and **Publish**  if the target factory uses Git).
```

### Checks after importing

```text
The target factory managed identity has the **Key Vault Secrets User**  role on the Key Vault
```

```text
A self-hosted integration runtime is created and registered in the target factory for the PostgreSQL linked service
```

```text
The Azure SQL server has **Allow Azure services and resources to access this server**  checked
```

```text
**Test connection**  succeeds on each linked service
```
## Check yourself

Try to answer each question before you open it.

??? Why connect Data Factory to Git?
You get version history, branches and reviews, and can save work without publishing it. Without Git every change is live the moment you publish.
???

??? What is a pipeline template?
A packaged pipeline that someone imports into another factory and then points at their own connections.
???
