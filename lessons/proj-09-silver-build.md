---
title: Silver 2: build the 21 Silver tables with notebooks
tag: Project
date: 2026-12-07
summary: Import and run six PySpark notebooks, then check the results and the data quality summary.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Silver 1 read and the Bronze checks passed
- `lh_silver` exists and is empty
- The seven notebooks imported in the first step below
- A running Spark session. The first run of the day takes a few minutes to start

## Part 3: Set up the notebooks

### Step 1: Import the notebooks

1. Open ws-bank-dev. Select **Import** at the top of the workspace, then **Notebook** > **From this computer**.
2. Select all seven .ipynb files supplied with this lab and upload them.

| Notebook | Builds |
|---|---|
| `nb_silver_01_reference` | branches, employees, products, merchant_categories, merchants, bank_holidays |
| `nb_silver_02_customers` | customers, customer_addresses, customer_segment_history |
| `nb_silver_03_accounts_cards` | accounts, account_holders, cards |
| `nb_silver_04_transactions` | transactions |
| `nb_silver_05_loans` | loan_applications, loans, loan_repayments |
| `nb_silver_06_external` | bureau_scores, crm_complaints, crm_complaint_notes, branch_targets, fx_rates |
| `nb_silver_07_dq_summary` | dq_summary |

3. Move all seven into the 03_transformation folder.

If your workspace has no **Import** button, create a notebook by hand, open the .ipynb in a text editor, and paste each cell in. Importing is quicker.

### Step 2: Attach the lakehouse

1. Open nb_silver_01_reference.
2. In the **Explorer** pane on the left, select **Add lakehouse** (or **Lakehouses** > **+**).
3. Choose **Existing lakehouse**, select **`lh_silver`**, and make it the **default**. Everything the notebook writes goes here.
4. Repeat for the other six notebooks.

Only lh_silver is attached. Bronze is read through its OneLake path instead, which the setup cell builds for you. That keeps the notebook working even if the Explorer pane is set up differently on a student machine.

### Step 3: Run the setup cell

1. In nb_silver_01_reference, select the first code cell and run it.
2. If your workspace is not called ws-bank-dev, change the WORKSPACE line first.

```text
WORKSPACE = "ws-bank-dev"
 
BRONZE = f"abfss://{WORKSPACE}@onelake.dfs.fabric.microsoft.com/lh_bronze.Lakehouse/Tables/dbo"
SILVER_SCHEMA = "dbo"
```

3. The cell prints the Bronze path. The first run takes a minute or two while the Spark session starts.
4. Test that Bronze can be read:

```text
bronze("branches").count()
```

5. It returns the number of Bronze rows, which is 50 times the number of runs so far.

The abfss:// address is how OneLake names a file path: workspace, then lakehouse, then the table folder. It is the same data the SQL endpoint shows, read directly by Spark.

## Part 4: Build the Silver tables

Run the notebooks in order. Each one is self-contained: setup cell first, then one cell per table, then a cell that checks the result. Expected row counts below come from a full Bronze load.

### Step 4: Reference tables

1. Open nb_silver_01_reference and select **Run all**.
2. Each table prints its row count as it is written.

| Silver table | Rows | Note |
|---|---|---|
| `branches` | 50 | From 100+ Bronze rows |
| `employees` | 600 |  |
| `products` | 25 |  |
| `merchant_categories` | 60 |  |
| `merchants` | 3,000 | Adds is_foreign |
| `bank_holidays` | 123 | From 124: one date is listed twice |

3. The check cell lists the counts together.

> Tip: branches drops from 100 rows to 50 and nobody wrote a list of branches. The rule did it. Ask yourself what happens after ten daily runs: Bronze holds 500 rows, Silver still holds 50.

This notebook also shows the small cleaning steps: F.initcap on a city, F.upper on a status code, F.to_date on a date written as text. Point out is_foreign on merchants, which is derived rather than copied: country_code != "IN". A derived column is calculated once here instead of in every report.

### Step 5: Customers and history

1. Open nb_silver_02_customers and select **Run all**.

| Silver table | Rows | Note |
|---|---|---|
| `customers` | 20,000 | One row per customer |
| `customer_addresses` | 24,000 | 20,000 current, 4,000 historical |
| `customer_segment_history` | 20,000+ | One row per segment period |

This notebook holds the two Slowly Changing Dimension Type 2 examples, which is the heart of the session.

**The address history comes from the source.** The core banking system already keeps old addresses, with valid_from, valid_to and is_current. Silver keeps that history and fills the open end date with 9999-12-31, so a date range query never has to handle a null.

**The segment history we build ourselves.** Nothing in the source tracks when a customer moved from MASS to AFFLUENT. But Bronze kept every version of the customer row, so we can reconstruct it.

![SCD Type 2: a new row for each period, with no row overwritten](img/sv-4.png)

The code uses two window functions. lag looks at the previous version to find where the segment actually changed, and lead looks at the next change to close the period.

```text
w = Window.partitionBy("customer_id").orderBy("updated_at")
changes = (versions
           .withColumn("prev_segment", F.lag("customer_segment").over(w))
           .filter(F.col("prev_segment").isNull()
                   | (F.col("prev_segment") != F.col("customer_segment"))))
```

Say it in words: "Line up every version of the customer in date order. Keep only the rows where the segment is different from the row before. Each of those is the start of a new period, and it ends when the next one starts."

**Why it matters, in banking terms.** A customer was MASS when they took a loan in 2024 and is AFFLUENT today. If we simply overwrote the segment, last year’s report would change every time a customer is upgraded, and the numbers would never match what was published. SCD Type 2 means history stays fixed.

> Interview: **Practice question.** "Our address history came from the source. What would we do if it did not?" The answer is the segment pattern, applied to addresses.

### Step 6: Accounts, holders and cards

1. Open nb_silver_03_accounts_cards and select **Run all**.

| Silver table | Rows | Note |
|---|---|---|
| `accounts` | 35,000 |  |
| `account_holders` | 40,000 | Adds allocation_factor |
| `cards` | 25,000 | Adds card_last4, is_expired |

> Tip: 40,000 holder rows cover 35,000 accounts, so some accounts have two holders. If we report "total balance by customer" and both holders get the full balance, the bank’s total doubles.

Silver solves it by counting the holders of each account and storing allocation_factor, which is 1 for a sole account and 0.5 for a two-holder account. Gold multiplies by that factor, and the total comes out right.

```text
w = Window.partitionBy("account_id")
out = (out.withColumn("holder_count", F.count("*").over(w))
          .withColumn("allocation_factor",
                      (F.lit(1.0) / F.col("holder_count")).cast("decimal(9,6)")))
```

This is the bridge table idea from the data modelling module, built for real.

### Step 7: Transactions

1. Open nb_silver_04_transactions and select **Run all**. This is the biggest table, so allow a few minutes.
2. Expected: **1,023,714 rows**, plus whatever the simulator added.

Three rules make this table safe to report on.

| Column | Rule | Why |
|---|---|---|
| `signed_amount` | A debit becomes negative, a credit stays positive | Adding up a column of amounts is meaningless when some are money in and some money out |
| `is_countable` | True only when the status is POSTED | The table holds 5,008 reversed transactions. A reversed payment never happened, so no total may include it |
| `is_foreign_currency` | True when original_currency is filled in | 19,882 card payments were made abroad. Gold joins these to the FX rates |

> Interview: **Scenario.** "A customer disputes a card payment and the bank reverses it. The row stays in the system with status REVERSED, because the bank must be able to prove what happened. But if our daily revenue report counts it, we overstate income by that amount. So Silver marks it, and every Gold measure filters on is_countable."

The check cell proves it: 5,008 rows with status REVERSED, and 0 of them countable.

### Step 8: Loans

1. Open nb_silver_05_loans and select **Run all**.

| Silver table | Rows | Note |
|---|---|---|
| `loan_applications` | 8,000 | Adds days_to_decision |
| `loans` | 4,977 | Adds repaid_pct, is_npa |
| `loan_repayments` | 60,342 | Adds is_overdue, shortfall |

> Tip: days_to_decision is the gap between the application date and the decision date. Calculate it once in Silver and every report agrees. Calculate it in each report and three analysts will produce three answers.

The check cell shows the application funnel by status, with the average days to decide, and the loan book by status with the average percentage repaid. Both are questions a credit manager actually asks.

### Step 9: External sources

1. Open nb_silver_06_external and select **Run all**.

| Silver table | Rows | Note |
|---|---|---|
| `bureau_scores` | 213,866 | From 214,500: 634 duplicates removed |
| `crm_complaints` | 6,000 | From 6,028: 28 duplicates removed |
| `crm_complaint_notes` | 11,933 | One row per note, or 6,000 if the Copy flattened the array |
| `branch_targets` | 3,600 | Months mapped to real dates |
| `fx_rates` | 5,000+ | One row per date and currency, or 10 per run with no history |

This notebook is where the cleaning is most visible, so spend the most time here.

**The two date formats.** Two of the twelve bureau files write 03/04/2026 instead of 2026-04-03. One to_date call cannot handle both, so we try one format, then the other:

```text
.withColumn("generated_on", F.coalesce(
    F.to_date("generated_on_raw", "yyyy-MM-dd"),
    F.to_date("generated_on_raw", "dd/MM/yyyy")))
coalesce returns the first value that is not null. The check cell confirms that no date is left unparsed. Ask yourself what would have happened without this: 35,750 rows with a null date, silently missing from every monthly report.
```

**The text in a number column.** credit_score holds NH for a customer with no credit history. Casting it to a number would turn every score into null, so we only cast when the value is digits:

```text
F.when(F.trim(F.col("credit_score")).rlike("^[0-9]+$"),
       F.col("credit_score").cast("int")).alias("credit_score")
```

The original text is kept in credit_score_raw, and dq_score_missing flags the row. Nothing is thrown away.

**The JSON fields.** In Bronze, resolution is the text {"code":"EXPLAINED","compensation_inr":250.0} and notes is a list. from_json turns the first into two real columns, and posexplode_outer turns the list into one row per note.

```text
res = F.from_json(F.col("resolution"),
                  "struct<code:string,compensation_inr:double>")
# ... res.getField("code"), res.getField("compensation_inr")
 
notes = F.from_json(F.col("notes"),
                    "array<struct<note_ts:string,author:string,text:string>>")
# ... F.posexplode_outer("notes").alias("note_seq", "note")
```

Say it in words: "One complaint with three notes becomes one row in the complaints table and three rows in the notes table, numbered 1, 2 and 3. Now we can count notes per complaint or search what an agent wrote, neither of which is possible while it is a block of text."

```text
posexplode_outer keeps a complaint that has no notes at all. Plain explode would drop it, which would quietly lose rows.
```

**If Bronze flattened the notes.** Where the Copy activity split the array into notes.note_ts, notes.author and notes.text, only the first note of each complaint reached Bronze. The notebook detects this and builds one note per complaint instead of all of them, so the table holds about 6,000 rows rather than 11,933. The rest were lost at ingestion and cannot be recovered here. To fix it, set **Treat array as string** on that Copy activity and reload the CRM files.

**The financial year.** The targets workbook has a column per month, Apr to Mar, with no year. For FY2025_26, April means April 2025 but January means January 2026. The notebook works out the year from the month number, so target_month_start is a real date that joins to a calendar.

**The exchange rates.** The history call gives one row holding two years of rates as JSON, and each daily call gives one row of rates. The notebook turns both into the same shape, one row per date and currency, and lets the daily value win where a date appears in both. That table is what converts a foreign card payment into rupees in Gold.

The notebook copes with either Bronze shape, a single rates column or one column per currency, and prints a message if fx_rates_history_raw is missing rather than failing. Without the history you get 10 rows per daily run, which is enough to show the shape but not enough to convert old transactions. The join in Step 12 will show null rates, which is an honest result worth discussing.

### Step 10: The data quality summary

1. Open nb_silver_07_dq_summary and select **Run all**.
2. It builds the table dq_summary and prints it.

Every Silver table carries columns that start with dq_. This notebook counts them in one place, so the state of the data is a number on a screen rather than a rumour.

| Flag | What it means |
|---|---|
| `dq_score_missing` | The bureau sent no usable credit score |
| `dq_date_format_odd` | The date arrived in the wrong format and had to be converted |
| `dq_customer_ref_missing` | A complaint has no customer, so it cannot be linked |
| `dq_resolved_before_opened` | A complaint was resolved before it was opened |
| `dq_phone_invalid` | A phone number is not 12 digits after cleaning |
| `dq_email_invalid` | An email does not look like an email |
| `dq_closed_without_date` | An account is closed but has no closing date |
| `dq_expiry_before_issue` | A card expires before it was issued |

> Tip: Silver does not delete bad rows. It marks them. A deleted row cannot be investigated, and the business often wants to know how bad the data is. Deleting also hides a problem that is getting worse.

Run this notebook after each Silver build. A flag count that jumps overnight means something changed at the source.

## Part 5: Check the layer and tell the story

### Step 11: Check everything landed

1. Open lh_silver and switch to the **SQL analytics endpoint**.
2. Run:

```sql
SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo' ORDER BY TABLE_NAME;
```

3. 21 tables are listed, plus dq_summary.
4. Prove the de-duplication in one query:

```sql
SELECT 'bronze' AS layer, COUNT(*) AS branch_rows FROM lh_bronze.dbo.branches
UNION ALL
SELECT 'silver', COUNT(*) FROM dbo.branches;
```

If the three-part name does not work across lakehouses in your workspace, run the two counts separately in each endpoint. The point is the same: Bronze grows with every run, Silver does not.

### Step 12: The five minutes that make Silver land

Close the session by showing what is now possible that was not possible before. Run these against lh_silver and talk through each one.

```text
-- 1. A real sum. In Bronze, amount was text and reversals were included.
SELECT txn_type, COUNT(*) AS txns, SUM(signed_amount) AS net_amount
FROM dbo.transactions WHERE is_countable
GROUP BY txn_type ORDER BY txns DESC;
 
-- 2. A clean breakdown. In Bronze this returned fifteen categories.
SELECT category, COUNT(*) AS complaints,
       ROUND(AVG(resolution_hours), 1) AS avg_hours_to_resolve
FROM dbo.crm_complaints GROUP BY category ORDER BY complaints DESC;
 
-- 3. History that holds still.
SELECT customer_segment, COUNT(*) AS customers
FROM dbo.customer_segment_history
WHERE '2026-06-30' BETWEEN valid_from AND valid_to
GROUP BY customer_segment;
 
-- 4. The data quality of the whole layer, on one screen.
SELECT table_name, issue_code, issue_rows, issue_pct
FROM dbo.dq_summary ORDER BY issue_rows DESC;
```

Query 3 is the one to dwell on. It asks what the customer base looked like on 30 June, months ago, and answers it correctly. That is the entire point of SCD Type 2, in one query.

> Tip: "Bronze answers the question ‘what did the source send us?’ Silver answers ‘what is true?’ Gold will answer ‘what does the business want to see?’ We have not changed a single fact. We removed copies, gave every value a type, spelled every code one way, opened the JSON, kept the history and marked what is wrong. Everything after this gets to assume the data is sound."

### The Silver schema

Keep this diagram handy. It shows every table, its key columns, and how each one joins to the others. The colours separate what the bank controls from what a partner sends.

![The 21 Silver tables and their joins](img/sv-5.png)

> Tip: The core banking tables in blue join on real keys, because they come from one database that enforces them. The partner sources in orange join on customer_number and branch_code, because an outside system never knows our internal IDs. That is why Silver keeps customer_number on the customers table even though customer_id is the real key.

The two green tables are the history. Neither is a thing the business has; both are periods of time. They are the only tables where one customer has more than one row, and that is deliberate.

### Next: Gold

Gold turns these clean tables into a galaxy schema: conformed dimensions for customer, account, date, branch, product and merchant, shared by several fact tables, with surrogate keys and the bridge table for joint account holders. The allocation factor, the countable flag and the SCD Type 2 history built here are what make those facts correct.

## Reference: Silver tables and common errors

### The 21 Silver tables

| Table | Rows | What Silver added |
|---|---|---|
| `branches` | 50 | Deduplicated, typed, city and state in title case |
| `employees` | 600 | Deduplicated, employee_name combined |
| `products` | 25 | Deduplicated, is_active as a real boolean |
| `merchant_categories` | 60 | Deduplicated |
| `merchants` | 3,000 | `is_foreign, is_online` |
| `bank_holidays` | 123 | Duplicate date removed |
| `customers` | 20,000 | `customer_name, age_years, phone_digits, DQ flags` |
| `customer_addresses` | 24,000 | SCD Type 2 with open end dates filled |
| `customer_segment_history` | 20,000+ | SCD Type 2 built from Bronze versions |
| `accounts` | 35,000 | `is_open, DQ flag for a closed account with no date` |
| `account_holders` | 40,000 | `allocation_factor, is_joint` |
| `cards` | 25,000 | `card_last4, is_expired` |
| `transactions` | 1,023,714 | `signed_amount, is_countable, is_foreign_currency` |
| `loan_applications` | 8,000 | `days_to_decision, is_approved` |
| `loans` | 4,977 | `repaid_pct, is_npa` |
| `loan_repayments` | 60,342 | `is_overdue, shortfall` |
| `bureau_scores` | 213,866 | Scores typed, bands standardised, both date formats parsed |
| `crm_complaints` | 6,000 | Categories standardised, resolution parsed, resolution_hours |
| `crm_complaint_notes` | 11,933 | One row per note, fewer if Bronze flattened the array |
| `branch_targets` | 3,600 | Months mapped to real dates, metric codes |
| `fx_rates` | 5,000+ | One row per date and currency, 10 per run without the history |

### Common errors

| Error | Cause | Fix |
|---|---|---|
| `Path does not exist on the Bronze path` | The workspace name is wrong, the lakehouse is not schema-enabled, or that table was never loaded. | Check WORKSPACE. If Bronze has no dbo folder, remove /dbo from the end of BRONZE. Check the table exists in Bronze. |
| `No default context found, please attach a lakehouse` | The notebook has no default lakehouse, or the session restarted without one. | Attach lh_silver in the Explorer pane and set it as default. This is per notebook, so check it in each one. |
| `TooManyRequestsForCapacity, HTTP 430` | The trial capacity ran out of Spark cores. Every open session holds some, even when idle. | In the Monitor hub, cancel sessions that are not needed. Stop a notebook session when you finish with it. Run one notebook at a time. |
| `UNRESOLVED_COLUMN for _ingested_at` | That Bronze table was loaded without the Additional columns. | The notebooks handle it. To restore the audit trail, add the two columns to that Copy activity and reload. |
| `UNRESOLVED_COLUMN for notes or rates` | The Copy activity flattened the nested field instead of keeping it as JSON text. | The notebooks handle both shapes. To get every note, set Treat array as string on that Copy and reload. |
| `Table or view not found` | The notebook has no default lakehouse attached. | Attach lh_silver in the Explorer pane and set it as default, then rerun the setup cell. |
| `AnalysisException: cannot resolve _ingested_at` | A Bronze table was loaded without the additional columns. | Check the Copy activity for that source has _ingested_at and _pipeline_run_id under Additional columns. |
| A Silver table has far more rows than expected | The de-duplication key is wrong for that table. | Check the key passed to latest_version. It must be the real business key. |
| `from_json returns null for every row` | The Bronze column is not valid JSON, or the struct definition does not match. | Select the raw column in Bronze and read one value. The field names in the struct must match exactly. |
| Dates all come back null | The format string does not match the text. | Print a few raw values. Use coalesce with two to_date calls when a source mixes formats. |
| The Spark session takes minutes to start | The first run of the day starts a new session. | Normal. Keep the session alive between notebooks. |
| `Py4JJavaError with an out of memory message` | A wide window over a very large table. | Run the transactions notebook on its own, and avoid running several notebooks at once on a trial capacity. |
