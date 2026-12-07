---
title: Gold 2: semantic model, Power BI and Excel
tag: Project
date: 2026-12-07
summary: Create a Direct Lake semantic model over wh_gold, define relationships once, then build a first report and connect Excel.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Gold 1 done: 12 tables in `wh_gold`, and the validation checks passed
- A Power BI licence is not needed to build the model in Fabric. Excel (desktop) is needed only for the last step

## Part 2: The semantic model

### Step 7: Explain it before building it

Start with the problem, as before.

"We have a perfect star schema. Now a branch manager wants a report. They open Power BI and see fct_transaction, dim_branch, dim_customer. What do they do? They do not know that branch_sk joins to branch_sk. They do not know that is_countable = 1 excludes reversed payments. They do not know whether to sum amount or signed_amount. Give the same tables to three analysts and you get three different revenue figures, all defensible, all different."

"The semantic model is the layer that stops that. It holds three things: the relationships, defined once by us. The measures, so Net Amount means one thing. And the business language, so fct_transaction becomes Transactions."

**The sentence that lands it:** "Gold made the data correct and fast. The semantic model makes it unambiguous. It is the difference between handing someone ingredients and handing them a dish."

| Storage mode | How it works | Cost |
|---|---|---|
| Import | Copies the data into Power BI, refreshes on a schedule | Fast, but a second copy and stale between refreshes |
| DirectQuery | Leaves data in place, queries the source every time | Always current, but slow |
| Direct Lake | Reads the Delta files in OneLake directly | Fast like import, current like DirectQuery, no copy |

"Direct Lake only exists because Gold already sits in OneLake as Delta files. Power BI reads the same files the Warehouse reads. No copy, no refresh schedule, no staleness."

### Step 8: Create the model

- Open wh_gold. On the ribbon, select **New semantic model**.
- Name: sm_bank_gold. Workspace: ws-bank-dev.

- Storage mode: **Direct Lake on SQL**.
- Expand **dbo**  > **Tables**  and tick the eleven tables below, then select **Confirm**.

| Dimensions | Bridge | Facts |
|---|---|---|
| `dim_date` | `br_account_customer` | `fct_transaction` |
| `dim_customer` |  | `fct_loan` |
| `dim_branch` |  | `fct_complaint` |
| `dim_product` |  | `fct_bureau_score` |
| `dim_merchant` |  |  |
| `dim_account` |  |  |

- Move sm_bank_gold into the 04_serving folder.

**Why there are two Direct Lake modes.** Direct Lake on SQL goes through the Warehouse’s SQL endpoint, so SQL-layer security such as row-level security still applies. Direct Lake on OneLake takes the shortest path to the files. A bank needs row-level security, so a branch manager sees only their branch, which makes the SQL option the right one here.

**There is no Publish button, and that is correct.** Power BI Desktop has one because the model lives on a laptop and has to be uploaded. This model was created in the workspace, so it is live already. No file, no upload, no two versions out of sync.

### Step 9: Create the relationships

A Warehouse has no foreign keys, so the model does not know these tables are related. We tell it once, here, and every report inherits it.

For each: **Manage relationships** > **+ New relationship**, fill in the four boxes, then **Save**. Every one is **One to many (1:\*)**,** Single **cross-filter direction, with** Assume referential integrity** ticked.

| # | From (the one) | Column | To (the many) | Column |
|---|---|---|---|---|
| 1 | `dim_date` | `date_sk` | `fct_transaction` | `date_sk` |
| 2 | `dim_customer` | `customer_sk` | `fct_transaction` | `customer_sk` |
| 3 | `dim_account` | `account_sk` | `fct_transaction` | `account_sk` |
| 4 | `dim_merchant` | `merchant_sk` | `fct_transaction` | `merchant_sk` |
| 5 | `dim_branch` | `branch_sk` | `fct_transaction` | `branch_sk` |
| 6 | `dim_product` | `product_sk` | `fct_transaction` | `product_sk` |
| 7 | `dim_customer` | `customer_sk` | `fct_loan` | `customer_sk` |
| 8 | `dim_branch` | `branch_sk` | `fct_loan` | `branch_sk` |
| 9 | `dim_customer` | `customer_sk` | `fct_complaint` | `customer_sk` |
| 10 | `dim_customer` | `customer_sk` | `fct_bureau_score` | `customer_sk` |

**The settings, worth saying as you do the first one.** One to many: one row in the dimension, many in the fact. Single cross-filter: the filter flows from dimension down to fact, not back up. Assume referential integrity: every fact row has a matching dimension row, which we proved in the validation, so Power BI can use a faster join.

**Point at relationship 2 when you create it.** "We are joining on customer_sk, not customer_id. dim_customer has 20,003 rows for 20,001 customers, because two changed segment. Join on customer_id and the relationship would be many-to-many and Power BI would complain. customer_sk is unique, so it is clean, and a transaction points at the version current when it happened."

**Point at 2, 7, 9 and 10 at the end.** Four facts, one customer dimension. Pick a segment and transactions, loans, complaints and credit scores all filter together.

**What we deliberately skip.** fct_loan has three date keys. A dimension can have only one active relationship to a table, so creating all three makes two of them inactive. Leave them. The clean fix is a second copy of the date dimension, usually called dim_date_disbursed.

## Part 3: Power BI and Excel

### Step 10: Build the report

The full build is in PowerBI_Report_Build.md, supplied with this lab. It has 20 DAX measures ready to paste and four report pages with every visual and its fields. In summary:

| Page | What it shows |
|---|---|
| Overview | KPI cards, monthly trend, region and channel |
| Customer 360 | One customer, with transactions, loans, complaints and credit scores |
| Branches | A table mixing transactions and loans in the same row |
| Risk and Service | Bureau score bands against our own NPA rate |

**The reason measures matter, and the point to make.** Right now an analyst can drag amount onto a chart and sum it. That number is wrong: it includes the 5,008 reversed transactions, and nothing warns them. The measure Net Amount has the filter built in, and hiding the raw column means they cannot reach it. That is the semantic model earning its place.

```text
Net Amount = CALCULATE ( SUM ( fct_transaction[signed_amount] ), fct_transaction[is_countable] = TRUE )
```

**The Customer 360 page is the closer.** Core banking, the CRM and the credit bureau on one page, filtered by one customer. Two of those systems have never heard of our customer ID. It works because every fact joins to the same dim_customer.

### Step 11: Connect Excel

This is the demonstration that lands with a business audience, because they keep the tool they already use.

- In ws-bank-dev, select the **...**  next to sm_bank_gold and choose **Analyze in Excel**. Or from Excel: **Insert**  > **PivotTable**  > **From Power BI**.
- Drag dim_branch[region] to Rows, dim_customer[customer_segment] to Columns, fct_transaction[amount] to Values, and dim_date[fiscal_year] to Filters.

- Select **Data**  > **Refresh All**  and watch it pull fresh numbers from Fabric.

> Tip: "The data is not in this workbook. There is a connection string in it, and Excel is querying a million rows sitting in OneLake. Hit refresh and you get today’s numbers. This is how you get a finance team off emailed spreadsheets: they keep Excel, they lose the stale copy."

**Four things to check before promising it at work:** an admin must enable the tenant setting for semantic models in Excel; the user needs Build permission on the model or Contributor on the workspace; free users need My workspace, Premium or an F64 capacity; and external users cannot connect this way at all.

**Two limitations.** Hierarchies do not carry across to Excel for Direct Lake models. Row-level security does still apply, which is why Direct Lake on SQL was the right choice in Step 8.
