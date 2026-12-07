---
title: Power BI on the Gold layer
tag: Project
date: 2026-12-07
summary: Connect to Databricks and to Synapse, build the model and measures and publish.
---

## Overview

Power BI can read the Gold layer in two ways. Both use the same Gold Delta files.

|  | Option A: Azure Databricks | Option B: Azure Synapse |
|---|---|---|
| Connects to | Databricks SQL warehouse | Synapse serverless SQL endpoint (-ondemand) |
| Relationships | Created automatically from Unity Catalog primary and foreign keys | Created manually (views have no keys) |
| Security | Unity Catalog permissions | Synapse and SQL permissions |
| Cost | SQL warehouse runs during queries and refresh, then auto-stops | Pay per data scanned |
| Users need | Databricks access | SQL access only |

## Prerequisites

- Databricks Lab Parts 4 and 5 completed
- Synapse Lab completed (for Option B)
- Power BI Desktop installed

### Option A: Connect to Databricks

### Create a SQL warehouse

1. In Databricks, select **Compute** > **SQL warehouses** > **Create SQL warehouse**.
2. Name: wh-insurance-bi. Cluster size: **2X-Small**. Type: **Serverless**. Auto stop: **10** minutes.
3. Select **Create**. Open the warehouse and select the **Connection details** tab.
4. Copy **Server hostname** and **HTTP path**.

The HTTP path of a SQL warehouse contains /sql/1.0/warehouses/. Use a SQL warehouse rather than an all-purpose cluster for reporting.

### Connect Power BI Desktop

1. Open a new Power BI Desktop file. Select **Get data** > **Azure** > **Azure Databricks** > **Connect**.
2. Enter the **Server hostname** and **HTTP path**. Data connectivity mode: **Import**. Select **OK**.
3. Authentication: **Microsoft Entra ID** > **Sign in** > **Connect**.
4. In the Navigator, expand insurance > gold and select the eight dim_ and fact_ tables. Select **Load**.
5. Select **Model view**. The relationships from the foreign keys are shown as lines.

Power BI reads foreign keys when tables are first added. If the keys were added after the tables were loaded, remove the tables and add them again.

### Option B: Connect to Synapse

1. In the Azure portal, open the Synapse workspace and copy the **Serverless SQL endpoint** (it contains -ondemand).
2. In a new Power BI Desktop file, select **Get data** > **Azure** > **Azure Synapse Analytics SQL** > **Connect**.
3. Server: the -ondemand endpoint. Database: gold_db. Data connectivity mode: **Import**. Select **OK**.
4. Sign in with **Microsoft account** and select **Connect**.
5. Select the eight gold. views and select **Load**.
6. In **Model view**, create the relationships in the table below by dragging each fact column onto the dimension column.

| From (fact) | To (dimension) |
|---|---|
| partner_key in all four facts | dim_partner[partner_key] |
| fact_tpa_settlement[provider_key] | dim_provider[provider_key] |
| fact_repair_invoice[shop_key] | dim_repair_shop[shop_key] |
| fact_bank_payment[settlement_date_key] | dim_date[date_key] |
| fact_tpa_settlement[service_date_key] | dim_date[date_key] |
| fact_repair_invoice[invoice_date_key] | dim_date[date_key] |
| fact_data_quality_issue[file_date_key] | dim_date[date_key] |

All relationships are many-to-one with single cross-filter direction. Always enter gold_db as the database; an empty Database connects to master, where the views do not exist.

Model settings (both options)

1. Select every column ending in _key and set **Summarize by** to **None**. Right-click and select **Hide in report view**.
2. Select dim_date > **Table tools** > **Mark as date table** > date column full_date.
3. Sort dim_date[month_name] by dim_date[month] (**Column tools** > **Sort by column**).

Measures

Select **Home** > **New measure** and create each measure. Store them in the related fact table.

```text
Cleared Amount = SUM ( fact_bank_payment[cleared_amount] )
Returned Amount = SUM ( fact_bank_payment[returned_amount] )
Payments = COUNTROWS ( fact_bank_payment )
Return Rate = DIVIDE ( CALCULATE ( [Payments], fact_bank_payment[status] = "RETURNED" ), [Payments] )
Billed Amount = SUM ( fact_tpa_settlement[billed_amount] )
Approved Amount = SUM ( fact_tpa_settlement[approved_amount] )
Approval Rate = DIVIDE ( [Approved Amount], [Billed Amount] )
Repair Total = SUM ( fact_repair_invoice[total_amount] )
DQ Issues = COUNTROWS ( fact_data_quality_issue )
```

Format Return Rate and Approval Rate as percentages.

### Report page

| Visual | Fields |
|---|---|
| Cards | Cleared Amount, Returned Amount, Return Rate, Approved Amount, Approval Rate, Repair Total |
| Clustered bar chart | Y-axis dim_provider[provider_name]; X-axis Approved Amount; tooltip Approval Rate |
| Clustered column chart | X-axis dim_repair_shop[shop_name]; Y-axis Repair Total |
| Matrix | Rows dim_partner[partner_name]; Columns fact_data_quality_issue[issue_code]; Values DQ Issues |
| Slicer | dim_date[year_month] |

Expected values (Day 1 to Day 3)

| Measure | Value |
|---|---|
| Payments | 39 |
| Cleared Amount | 49,177.03 |
| Returned Amount | 11,242.38 |
| Return Rate | 20.5% |
| Billed Amount | 89,708.48 |
| Approved Amount | 72,766.66 |
| Approval Rate | 81.1% |
| Repair Total | 61,277.97 |
| DQ Issues | 18 (16 errors, 2 warnings) |

Both connection options return the same values.

### Publish to the Power BI service

1. Select **Home** > **Publish** and choose a workspace. A semantic model and a report are created in the service.
2. In the workspace, open the semantic model **Settings** > **Data source credentials** > **Edit credentials** and sign in with OAuth2.
3. Under **Refresh**, turn on scheduled refresh and set a time after the nightly pipeline finishes.

| Requirement | Detail |
|---|---|
| License | Sharing a workspace requires Power BI Pro, Premium Per User, or Fabric capacity. A free license publishes to My workspace only. |
| Gateway | Not required. Databricks and Synapse are cloud services. |
| Semantic model | The tables, relationships, measures, and refresh settings. Several reports can connect to one shared semantic model. |
## Check yourself

Try to answer each question before you open it.

??? Databricks or Synapse as the Power BI source?
Databricks creates relationships automatically from Unity Catalog keys and uses a warehouse that stops itself. Synapse bills per data scanned but views have no keys, so relationships are built by hand.
???
