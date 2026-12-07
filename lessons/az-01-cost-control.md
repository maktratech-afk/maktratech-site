---
title: Cost control: set up before you build
tag: Project
date: 2026-12-07
summary: Create a budget alert, pick safe settings and check your spending after every session.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- An Azure account (free account is fine)
- Nothing else. This is the first lesson to do.

## Why this comes first

Some Azure features charge by the hour as soon as they exist, even when nothing uses them. One setting left on can cost more in a week than all the lab work combined. A budget alert is your smoke detector.

## Overview

Most resources used in these labs cost very little. Some Azure features, however, charge by the hour as soon as they are enabled or created, even when nothing is using them. A single setting left on can cost more in a week than all the lab work combined. Follow this guide before creating any resource, and check your costs at the end of every session.

## Step 1: Create a budget alert

Do this once, on the first day, before creating any resources.

1. In the Azure portal, search for **Cost Management** and open it.
2. Select **Budgets** > **+ Add**.
3. Scope: your subscription.
4. Name: budget-training. Reset period: **Monthly**.
5. Amount: an amount you are comfortable spending in a month (for example, ₹2,000 or $25).
6. Select **Next**. Add alert conditions at **50%** and **80%** of the budget, and enter your email address.
7. Select **Create**.

A budget sends an email when spending reaches the alert level. It does not stop resources.

## Step 2: Use one storage account for all labs

Create a single ADLS Gen2 storage account for the whole course. For each new lab, create a new container or folder inside this account instead of creating a new storage account.

| Setting | Value |
|---|---|
| Resource group | rg-insurance-dev |
| Storage account name | insuranceadls<your initials> |
| Region | The same region for all course resources (for example, East US) |
| Performance | **Standard** |
| Redundancy | **Locally-redundant storage (LRS)** |
| Hierarchical namespace (Advanced tab) | **Enabled** |
| SFTP (Advanced tab) | **Disabled** |
| Access tier | **Hot** |
| Data protection tab | Leave defaults. Do not enable backup. |

## Step 3: Settings and resources to avoid

The items below charge by the hour while they exist or are enabled, whether or not they are used. None of them are required for the labs.

| Item | Where it appears | What to do |
|---|---|---|
| SFTP on a storage account | Storage account > Settings > SFTP. Shows in Cost analysis as the meter **SSH File Transfer Protocol LRS Hour Enabled**. | Keep disabled. If the toolbar shows **Disable SFTP**, it is on; select it to turn it off. |
| Premium file shares | Storage account with Performance **Premium** and kind **FileStorage** | Do not create. Delete any FileStorage account that is not required. |
| Azure Backup for file shares | Recovery Services vault; adds a lock named AzureBackupProtectionLock to the storage account | Do not enable backup for lab resources. |
| Databricks Secure Cluster Connectivity | Databricks workspace creation > Networking tab | Set **Secure Cluster Connectivity (No Public IP)** to **No**. When set to Yes, a NAT gateway is created and billed hourly. |
| Running Databricks clusters | Databricks > Compute | Always set **Terminate after 15 minutes of inactivity**, and terminate the cluster at the end of each session. |
| Photon acceleration | Databricks compute settings | Leave unchecked. |
| Data Flow debug in Data Factory | Data Factory canvas > **Data flow debug** toggle | Turn off when not actively testing a data flow. |
| Azure SQL Database outside the free offer | SQL database creation | Use **SQL database (Free offer)** with **Auto-pause the database until next month**. |
| Geo-redundant storage (GRS, RA-GRS) | Storage account > Data management > Redundancy | Use **LRS**. |
| Microsoft Defender for Cloud plans | Defender for Cloud > Environment settings | Leave plans off for lab subscriptions. |

## Step 4: Check your costs

### Cost by resource

1. Open **Cost Management** > **Cost analysis**.
2. Confirm the scope is your subscription.
3. In the **View** list, select **Resources** (or **Cost by resource**).
4. Review the resources from highest to lowest cost.
5. Select the arrow next to a resource to see its meters. The meter name shows exactly what is being charged.

### Cost by day

1. In Cost analysis, select **View** > **Daily costs**.
2. Look for days where the cost is higher than usual and compare them with what you created on those days.

During normal lab work, storage operations, Key Vault, and Data Factory pipeline runs each cost only a few rupees or cents per day. A resource costing more than that every day while you are not working on it has a setting that needs to be turned off.

## Step 5: End-of-session checklist

- Databricks: open **Compute** and select **Terminate** on every running cluster
- Data Factory: turn off **Data flow debug** if it is on
- Data Factory: disable any test triggers you no longer need (**Manage** > **Triggers**)
- Storage accounts: confirm SFTP is disabled
- Cost analysis: check that today’s cost is in the expected range

### If you see an unexpected charge

1. In Cost analysis, open the resource and find the meter causing the charge.
2. Turn off the setting or delete the resource that is not needed.
3. If deleting a resource fails with the code **ScopeLocked**, open the resource > **Settings** > **Locks** and delete the lock first. If the lock is named AzureBackupProtectionLock, stop the backup and delete the backup data in the Recovery Services vault, then delete the lock.
4. Check Cost analysis the next day to confirm the daily cost has dropped.
5. To request a refund for charges from an unused feature, open **Help + support** > **Create a support request**, select Issue type **Billing**, and describe the resource, the meter name, and the dates. Attach a screenshot from Cost analysis.

### Clean up at the end of the course

1. Open the resource group rg-insurance-dev.
2. Select **Delete resource group**, type the name to confirm, and select **Delete**.
3. Delete any other resource groups created for the course, such as the Databricks managed resource group if it remains.
4. Delete the budget if it is no longer needed.

Deleting the resource group deletes every resource inside it. Download any files or scripts you want to keep before deleting.

## Check yourself

Try to answer each question before you open it.

??? Does a budget alert stop resources when you reach the limit?
No. It sends an email at the alert levels, for example 50% and 80%. It does not stop anything, so you must still delete or stop resources yourself.
???

??? Why use one storage account for the whole course?
Each new account is another thing to secure, name and track. One account with a container or folder per lab keeps the bill and the clean-up simple.
???
