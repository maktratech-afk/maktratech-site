---
title: Databricks 4: Gold layer as a star schema
tag: Project
date: 2026-12-07
summary: Build dimension and fact tables with keys, unknown members and a data-quality fact.
---

![Gold star schema](img/az-gold-star.png)

## Overview

Gold is modelled as a star schema. Fact tables hold business events and their amounts; dimension tables describe the partner, provider, shop, and date. Power BI and Synapse read these tables.

```kql
dim_date
|
dim_partner -- fact_bank_payment
dim_partner -- fact_tpa_settlement -- dim_provider
dim_partner -- fact_repair_invoice -- dim_repair_shop
dim_partner -- fact_data_quality_issue
```

| Table | Type | Grain (one row per) |
|---|---|---|
| dim_date | Dimension | Calendar day 2025-01-01 to 2027-12-31, plus Unknown |
| dim_partner | Dimension | Partner feed: BANK, TPA, REPAIR |
| dim_provider | Dimension | TPA provider, plus Unknown |
| dim_repair_shop | Dimension | Repair shop, plus Unknown |
| fact_bank_payment | Fact | Valid bank payment |
| fact_tpa_settlement | Fact | Valid TPA settlement |
| fact_repair_invoice | Fact | Valid repair invoice |
| fact_data_quality_issue | Fact | Error or warning on a Silver record |

Design

| Item | Design |
|---|---|
| Date key | Integer in yyyyMMdd format, for example 20261012 |
| Provider and shop keys | xxhash64 of the name, so a name always gets the same key when Gold is rebuilt |
| Unknown member | Key -1 in every dimension, used when a value is missing |
| Business references | bank_ref, tpa_ref, invoice_no stay in the facts |
| Fact content | VALID Silver rows only; invalid rows are in fact_data_quality_issue |
| Rebuild | CREATE OR REPLACE on every run |
| Storage | External Delta tables at lakehouse/gold/<table> so Synapse can read them |
| Keys | Informational primary keys on dimensions and foreign keys on facts in Unity Catalog |

## Prerequisites
- Databricks Lab Parts 2 and 3 completed with all tests passing
- Notebook 04_gold_star.ipynb

## Step 1: Run the Gold notebook

1. Import 04_gold_star.ipynb into the insurance-lakehouse folder.
2. Open it, select **Connect**, and select **Run all**.

| Notebook section | What it does |
|---|---|
| Before Step 0 | Removes foreign keys from a previous run so the tables can be rebuilt (prints skipped on the first run) |
| Step 0 | Drops summary tables from an earlier version, if they exist |
| Steps 1 to 4 | Build the four dimensions |
| Steps 5 to 8 | Build the four facts |
| Steps 9 to 11 | Check facts against Silver, orphan keys, and duplicate dimension keys |
| Step 12 | Example star-schema queries |
| Step 13 | Confirm the Delta storage location |
| Final step | Add 4 primary keys and 10 foreign keys |

## Step 2: Verify

| Check | Expected (Day 1 and Day 2 data) |
|---|---|
| fact_bank_payment | 31 rows, amount 50317.27 |
| fact_tpa_settlement | 24 rows, approved amount 58418.66 |
| fact_repair_invoice | 21 rows, total amount 52702.97 |
| fact_data_quality_issue | 15 rows: 13 errors, 2 warnings |
| Orphan keys | 0 for every relationship |
| Duplicate dimension keys | 0 for every dimension |
| Constraints | 4 PRIMARY KEY and 10 FOREIGN KEY |
| Storage | format is delta; location ends with /gold/fact_bank_payment |

### Example query

```text
%sql
SELECT d.year_month, pr.provider_name,
SUM(f.approved_amount) AS approved_amount,
ROUND(SUM(f.approved_amount) / SUM(f.billed_amount), 4) AS approval_rate
FROM insurance.gold.fact_tpa_settlement f
JOIN insurance.gold.dim_provider pr ON f.provider_key = pr.provider_key
JOIN insurance.gold.dim_date d ON f.service_date_key = d.date_key
GROUP BY d.year_month, pr.provider_name
ORDER BY d.year_month, pr.provider_name;
```

Memorial Hermann shows an approval rate of 0.8466 for 2026-10.

## Step 3: View the model in Catalog Explorer

1. Select **Catalog** > insurance > gold > fact_tpa_settlement.
2. Open the **Overview** tab. Primary and foreign key columns are marked.
3. Open the **Lineage** tab and select **See lineage graph**. The graph shows Bronze, Silver, and Gold tables connected.
4. Open the **History** tab. Each rebuild of the table is listed as a version.

### Primary and foreign keys

Unity Catalog primary and foreign keys are informational: they are not enforced when data is written. They document the model, and Power BI reads them to create relationships automatically when the tables are added from the Azure Databricks connector. Primary key columns must be set to NOT NULL before the key is added.
## Check yourself

Try to answer each question before you open it.

??? What is the grain of a fact table and why decide it first?
The grain says what one row means, for example one valid TPA settlement. Every measure and key must be true at that grain, so deciding it first prevents double counting.
???

??? Why add an Unknown member to a dimension?
Facts with a missing provider still need a key. An Unknown row keeps joins from dropping money and makes the gap visible.
???
