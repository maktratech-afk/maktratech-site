---
title: The seven data sources of the banking project
tag: Project
date: 2026-12-07
summary: What each of the seven sources is, its real-world equivalent, its files and how it reaches Fabric.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lessons 1 and 2 done
- The banking_source_data package downloaded and unzipped (about 180 MB)

> Important: This lesson describes the seven sources. Source numbers follow the Bronze lessons: S04 is branch targets (Excel), S05 is bank holidays and S07 is exchange rates. In this build the core banking tables live in a local PostgreSQL database (next lesson), not in a Fabric SQL database, so ignore any older wording that says otherwise.

## 1. Overview

The project uses seven sources. Five are provided as files in **banking_source_data.zip**, one is a free public API, and one is a live event stream created by a provided script. All data is synthetic: it does not belong to any real bank or person, and card numbers are masked.

![Figure 1: How each source reaches Fabric](img/p01b-1.png)

| ID | Source | Real-world equivalent | How you get it |
|---|---|---|---|
| S01 | Core banking system | The bank’s main transaction database | ZIP: 14 CSV files + SQL scripts |
| S02 | Credit bureau scores | Monthly files sent by a credit bureau | ZIP: 12 CSV files |
| S03 | CRM complaints | Daily export from the CRM application | ZIP: 1 history file + 60 daily JSON files |
| S04 | Branch targets | Excel file maintained by Finance | ZIP: 2 Excel workbooks |
| S05 | Bank holidays | Reference list from Operations | ZIP: 1 CSV file |
| S06 | Card authorisations | Live feed from the card processor | ZIP: Python simulator script |
| S07 | Exchange rates | Market data API | Public API, called from Fabric (no file) |

## 2. Download the files

1. Download [banking_source_data.zip](https://drive.google.com/file/d/1YtziCCkUs7iFkaYQTw4sFueC8_VK76bS/view) from Google Drive (about 40 MB).
2. Unzip it on your computer (about 180 MB after unzipping).
3. Check that the folder structure matches the one below.

banking_source_data/

README.txt

07_fx_rates_api.txt exchange rate API URLs

01_core_banking/

load_order.csv table load order, expected rows

sql/01_create_tables.sql creates 14 tables (schema core)

sql/02_validate_load.sql row count check

csv/ 14 CSV files, one per table

02_credit_bureau/ bureau_scores_YYYYMM.csv (12)

03_crm_complaints/ history file + 60 daily files

04_branch_targets/ 2 Excel workbooks

05_reference/ bank_holidays.csv

06_card_stream/ card_auth_simulator.py,

sample_event.json

## 3. Source details

### S01: Core banking system

The bank’s operational database, normalised (3NF), with data from **1 Nov 2024 to 30 Oct 2026**. In Fabric it is created as a SQL database (sqldb_core_banking, schema core). Every table has created_at and updated_at columns, which are used for incremental loading.

| Load order | Table | Rows | Primary key |
|---|---|---|---|
| 1 | branches | 50 | branch_id |
| 2 | employees | 600 | employee_id |
| 3 | customers | 20,000 | customer_id |
| 4 | customer_addresses | 24,000 | address_id |
| 5 | products | 25 | product_id |
| 6 | accounts | 35,000 | account_id |
| 7 | account_holders | 40,000 | account_id + customer_id |
| 8 | cards | 25,000 | card_id |
| 9 | merchant_categories | 60 | mcc_code |
| 10 | merchants | 3,000 | merchant_id |
| 11 | transactions | about 1,020,000 | transaction_id |
| 12 | loan_applications | 8,000 | application_id |
| 13 | loans | about 5,000 | loan_id |
| 14 | loan_repayments | about 60,000 | repayment_id |

Exact row counts are in load_order.csv. Tables must be loaded in this order because of the foreign keys (parents before children).

**How it gets into Fabric (Module 3):** create sqldb_core_banking → run 01_create_tables.sql → upload the CSV folder to the lh_setup lakehouse → load each file into its table in load order → run 02_validate_load.sql.

> Note: In a real project the core banking database already exists and the data engineer only reads from it. The lh_setup lakehouse is used only to fill the simulated source; it is not part of the data platform.

### S02: Credit bureau scores

| Item | Detail |
|---|---|
| Files | bureau_scores_YYYYMM.csv, one per month, Oct 2025 – Sep 2026 |
| Columns | bureau_ref, customer_ref, report_month, credit_score, score_band, active_loans_count, total_outstanding, enquiries_last_6m, dpd_30_plus_flag, generated_on |
| Rows | About 18,000 per file |
| Join to core banking | customer_ref = customers.customer_number |
| Landing folder | lh_bronze → Files/landing/bureau/ |
| Loaded by | Data pipeline (Module 5) |

### S03: CRM complaints

| Item | Detail |
|---|---|
| Files | crm_complaints_history_until_20260831.json (initial load) and crm_complaints_YYYYMMDD.json (one per day, 1 Sep – 30 Oct 2026) |
| Format | JSON array; each complaint has nested resolution (object) and notes (array) |
| Records | About 5,500 in history; about 550 across the daily files |
| Join to core banking | customer_ref = customers.customer_number |
| Landing folder | lh_bronze → Files/landing/crm/ |
| Loaded by | Copy job (Module 5) |

{

"complaint_id": "CMP505992",

"customer_ref": "C10012620",

"opened_at": "2026-10-30T01:21:34",

"channel": "Email",

"category": "Card",

"sub_category": "Card not received",

"priority": "High",

"status": "Resolved",

"assigned_team": "Cards Operations",

"resolved_at": "2026-10-30T20:51:34",

"resolution": { "code": "FIXED", "compensation_inr": 0.0 },

"notes": [

{ "note_ts": "2026-10-30T05:07:34", "author": "agent34",

"text": "Issue reproduced" }

]

}

### S04: Exchange rates (API)

Free public API with European Central Bank reference rates. No key or sign-up is needed. The bank uses INR as its base currency.

| Use | URL |
|---|---|
| Latest rates | https://api.frankfurter.dev/v1/latest?base=INR&symbols=USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF |
| One date | https://api.frankfurter.dev/v1/2026-10-30?base=INR&symbols=USD,EUR,GBP |
| History (initial load) | https://api.frankfurter.dev/v1/2024-11-01..2026-10-30?base=INR&symbols=USD,EUR,GBP |

1. Paste the **Latest rates** URL into a browser.
2. Confirm a JSON response with base, date, and rates is returned.
3. The same URLs are used in the Data pipeline REST connector in Module 5.

### S05: Branch targets

| Item | Detail |
|---|---|
| Files | branch_targets_FY2025_26.xlsx, branch_targets_FY2026_27.xlsx (financial year April – March) |
| Layout | Sheet **Targets**; title rows 1–2; headers in row 4; one column per month (Apr … Mar) and an FY Total formula column |
| Rows | 150 per file (50 branches × 3 metrics: Deposits, Loan Disbursement, New Accounts) |
| Landing folder | lh_bronze → Files/landing/targets/ |
| Loaded by | Dataflow Gen2 (Module 5): skip title rows, promote headers, unpivot months |

### S06: Card authorisations (stream)

There is no file for this source. Events are created live by card_auth_simulator.py, which runs in a Fabric notebook and sends events to an Eventstream custom endpoint.

| Field | Example | Field | Example |
|---|---|---|---|
| auth_id | UUID | currency | INR |
| event_ts | 2026-10-31T09:15:42Z | amount | 1249.00 |
| card_id | 10457 (core.cards) | channel | POS / ECOM / ATM |
| merchant_id | 1832 (core.merchants) | entry_mode | CHIP / CONTACTLESS / ONLINE |
| merchant_country | IN | response_code | 00 Approved, 05, 51, 54 |

About 2% of the traffic follows suspicious patterns (same card in several countries within seconds, very high amounts, rapid repeated payments). These are used for the fraud alerts in Module 9.

### S07: Bank holidays

| Item | Detail |
|---|---|
| File | bank_holidays.csv (2024–2027) |
| Columns | holiday_date, holiday_name, holiday_type (National, Regional, Bank Rule) |
| Content | National holidays, Good Friday, and the second and fourth Saturdays |
| Landing folder | lh_bronze → Files/landing/reference/ |
| Used for | dim_date (is_bank_holiday, working day flags) |

## 4. Uploading files to a lakehouse

In production, partner files arrive automatically (for example through SFTP or an integration). In this course the files are uploaded manually to simulate that delivery. The lakehouses are created in Module 2.

1. Open the workspace ws-bank-dev and open the lakehouse (for example lh_bronze).
2. In the Explorer, select **Files** → **…** → **New subfolder** → landing.
3. Inside landing, create subfolders bureau, crm, targets, reference.
4. Select a subfolder → **…** → **Upload** → **Upload files** (or **Upload folder**) → choose the files from the unzipped folder → **Upload**.
5. Refresh the Explorer and confirm the files are listed.

| Lakehouse folder | Upload from | Module |
|---|---|---|
| lh_setup → Files/core_banking/ | 01_core_banking/csv/ (all 14 files) | 3 |
| lh_bronze → Files/landing/bureau/ | 02_credit_bureau/ (12 files) | 5 |
| lh_bronze → Files/landing/crm/ | 03_crm_complaints/ (61 files) | 5 |
| lh_bronze → Files/landing/targets/ | 04_branch_targets/ (2 files) | 5 |
| lh_bronze → Files/landing/reference/ | 05_reference/bank_holidays.csv | 5 |

> Note: Upload files only when the module asks for it. Some modules upload files one at a time to show how incremental loads pick up new files.

## 5. Summary

| Source | Provided as | First stop in Fabric | Ingestion item | Module |
|---|---|---|---|---|
| Core banking | CSV + SQL | sqldb_core_banking | Data pipeline (incremental) | 3, 4 |
| Credit bureau | CSV | lh_bronze Files | Data pipeline | 5 |
| CRM complaints | JSON | lh_bronze Files | Copy job | 5 |
| Exchange rates | API | API call | Data pipeline (REST) | 5 |
| Branch targets | Excel | lh_bronze Files | Dataflow Gen2 | 5 |
| Bank holidays | CSV | lh_bronze Files | Data pipeline | 5 |
| Card authorisations | Simulator script | Eventstream | Eventstream → Eventhouse | 9 |
