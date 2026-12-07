---
title: Databricks 3: the Silver notebook, cleaning real problems
tag: Project
date: 2026-12-07
summary: Trim, case, dates, currency, placeholders, duplicates and data-quality flags in PySpark.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson 13 done: the three Bronze tables are loaded
- The notebook `02_silver` imported into your workspace and attached to the same compute

## Purpose

The 02_silver notebook reads the three Bronze tables, cleans and converts every column, applies data quality rules, removes duplicates, and writes three Silver tables. Silver is the first layer that analysts and the Gold layer can trust.

| Bronze table (input) | Silver table (output) | Key |
|---|---|---|
| `insurance.bronze.bank_settlement` | `insurance.silver.bank_settlement` | `bank_ref` |
| `insurance.bronze.tpa_settlement` | `insurance.silver.tpa_settlement` | `tpa_ref` |
| `insurance.bronze.repair_invoice` | `insurance.silver.repair_invoice` | `invoice_no` |

## Cleanup scenarios covered

| Scenario | Example in the files | How Silver handles it |
|---|---|---|
| Extra spaces | ` BNK202610120004 , methodist hospital ` | Trim and replace repeated spaces with one space |
| Mixed case | `cleared, Cleared , returned` | Upper case for codes and status |
| Inconsistent names | `Memorial Hermann, memorial hermann,  MEMORIAL HERMANN ` | Match to a provider reference list; title case for shop names |
| Currency symbols and separators | `$1,250.50, 4,500.00, $620.00` | Remove $, commas, and spaces, then convert to decimal |
| Placeholder and blank values | `N/A, blank claim_id, blank amount` | Convert to null; flag as MISSING_... or INVALID_... |
| Different date formats | `2026-10-11, 10/11/2026, 11-Oct-2026` | Try each format until one works |
| Negative amounts | `-300.00, -150.00` | Flag NEGATIVE_AMOUNT |
| Invalid status | `PENDING` | Flag INVALID_STATUS |
| Approved more than billed | billed 3200, approved 3650 | Flag APPROVED_MORE_THAN_BILLED |
| Service date after the file date | service date 2026-11-05 in the 2026-10-12 file | Flag SERVICE_DATE_AFTER_FILE_DATE |
| Total does not match its parts | labor 700 + parts 1450, total 2400 | Flag TOTAL_MISMATCH |
| Missing part of a total | parts blank, labor 300, total 300 | Calculate parts as total minus labor; warning PARTS_AMOUNT_DERIVED |
| Zero-value invoice | all amounts 0.00 | Warning ZERO_AMOUNT_INVOICE |
| Exact duplicate rows | `BNK202610120013 twice` | Keep one row |
| Corrected row in the same file | `TPA202610120009 negative, then corrected` | Keep the row with fewer errors |
| Status change on a later day | `BNK202610110003 CLEARED on Day 1, RETURNED on Day 2` | Keep the newest file; record_versions = 3 |

## Design rules

| Rule | Reason |
|---|---|
| Invalid rows are kept and flagged | Rows are never dropped silently. dq_status is VALID or INVALID, and dq_errors lists every rule the row failed. Gold uses only valid rows; the operations team uses the error list. |
| Errors and warnings are separate | `dq_errors make a row invalid. dq_warnings mark values that need review but are still usable.` |
| Bad values become null instead of failing | `try_cast and try_to_timestamp return null for values that cannot be converted, so one bad value does not stop the job.` |
| One row per business key | Duplicates and later updates are resolved so each payment, settlement, or invoice appears once. |
| Silver is rebuilt from Bronze | Each run overwrites Silver from the full Bronze history, so a corrected rule is applied to all past data. |

## Languages and PySpark functions used

The notebook is written in PySpark (the Python API for Spark). F is the short name for pyspark.sql.functions. A few expressions use Spark SQL functions through F.expr.

| Function | Type | Used for |
|---|---|---|
| `spark.table(name)` | PySpark | Read a table as a DataFrame |
| `df.select(...), .alias(name)` | PySpark | Choose and rename columns |
| `df.withColumn(name, expr)` | PySpark | Add or replace a column |
| `F.col(name)` | PySpark | Refer to a column |
| `F.trim, F.upper, F.initcap` | PySpark | Remove spaces, upper case, title case |
| `F.regexp_replace(col, pattern, replacement)` | PySpark | Replace text that matches a pattern |
| `F.when(condition, value).otherwise(value)` | PySpark | If-then-else logic |
| `F.coalesce(a, b, ...)` | PySpark | First value that is not null |
| `F.lit(value)` | PySpark | A fixed value |
| `F.expr("...")` | PySpark running Spark SQL | Use a SQL expression such as try_cast |
| `try_cast(x AS type)` | Spark SQL | Convert a value; null if conversion fails |
| `try_to_timestamp(x, format), to_date(...)` | Spark SQL | Parse a date in a given format; null if it does not match |
| `F.date_format(date, "yyyy-MM")` | PySpark | Format a date as year-month |
| `F.array(...), F.filter(array, function), F.size(array)` | PySpark | Build the list of issue codes, remove empty entries, count them |
| `F.array_join(array, ", ")` | PySpark | Turn a list into one text value |
| `Window.partitionBy(...).orderBy(...)` | PySpark | Define groups of rows and their order |
| `F.row_number().over(window)` | PySpark | Number rows inside each group |
| `F.count(...).over(window)` | PySpark | Count rows inside each group without collapsing them |
| `df.join(other, on, how)` | PySpark | Join to the provider reference list |
| `df.groupBy(...).agg(...)` | PySpark | Summary counts |
| `df.unionByName(other)` | PySpark | Stack DataFrames with the same columns |
| `df.write.mode("overwrite").saveAsTable(name)` | PySpark | Save the result as a Delta table |
| `display(df)` | Databricks | Show a DataFrame as a table in the notebook |

## Step 1: Helper functions

Each cleaning rule is written once as a function and used for all three partners.

```python
def clean_text(col_name):
    c = F.regexp_replace(F.trim(F.col(col_name)), r"\s+", " ")
    return F.when(c == "", None).otherwise(c)
```

| Line | What it does |
|---|---|
| `F.trim(F.col(col_name))` | Removes spaces at the start and end. |
| `F.regexp_replace(..., r"\s+", " ")` | Replaces any run of spaces inside the text with one space. |
| `F.when(c == "", None).otherwise(c)` | Turns empty text into null so blanks are treated as missing. |

```python
def clean_code(col_name):
    return F.upper(clean_text(col_name))
 
def to_int(col_name):
    return F.expr(f"try_cast(trim({col_name}) AS INT)")
 
def to_amount(col_name):
    return F.expr(f"try_cast(regexp_replace({col_name}, '[$, ]', '') AS DECIMAL(12,2))")
```

| Function | What it does |
|---|---|
| `clean_code` | Cleans the text and converts it to upper case. Used for IDs and status codes, so cleared and Cleared both become CLEARED. |
| `to_int` | Converts text to a whole number. N/A, blanks, and other text become null. |
| `to_amount` | Removes $, commas, and spaces with the pattern [$, ], then converts to DECIMAL(12,2). $1,250.50 becomes 1250.50. |

```python
def to_date_multi(col_name):
    c = f"trim({col_name})"
    return F.coalesce(
        F.expr(f"to_date(try_to_timestamp({c}, 'yyyy-MM-dd'))"),
        F.expr(f"to_date(try_to_timestamp({c}, 'MM/dd/yyyy'))"),
        F.expr(f"to_date(try_to_timestamp({c}, 'dd-MMM-yyyy'))"),
    )
```

Tries each date format in order and keeps the first one that works. 10/11/2026 is read as month/day/year (US format). A value that matches none of the formats becomes null.

```python
def file_date():
    return F.expr("to_date(try_to_timestamp(regexp_extract(_source_file, '([0-9]{8})', 1), 'yyyyMMdd'))")
 
def issue_list(*checks):
    arr = F.array(*[F.when(cond, F.lit(code)) for cond, code in checks])
    return F.filter(arr, lambda x: x.isNotNull())
```

| Function | What it does |
|---|---|
| `file_date` | Takes the eight digits from the file name (BANK_20261012.csv gives 20261012) and converts them to a date. |
| `issue_list` | Receives pairs of (condition, code). For each condition that is true, the code is added to a list; false conditions are removed. The result is a list such as [MISSING_CLAIM_ID, NEGATIVE_AMOUNT] or an empty list. |

```python
def keep_latest(df, key_col):
    w = Window.partitionBy(key_col).orderBy(
        F.col("file_date").desc(), F.size("dq_errors").asc(), F.col("_ingested_at").desc())
    return (df
            .withColumn("record_versions", F.count(F.lit(1)).over(Window.partitionBy(key_col)))
            .withColumn("_rn", F.row_number().over(w))
            .filter(F.col("_rn") == 1)
            .drop("_rn"))
 
def finish(df):
    return (df
            .withColumn("dq_status", F.when(F.size("dq_errors") == 0, "VALID").otherwise("INVALID"))
            .withColumn("_silver_loaded_at", F.current_timestamp()))
```

| Line | What it does |
|---|---|
| `Window.partitionBy(key_col)` | Groups the rows by the business key, for example all rows for one bank_ref. |
| `.orderBy(file_date desc, size(dq_errors) asc, _ingested_at desc)` | Inside each group: newest file first, then the row with the fewest errors, then the latest load. |
| `record_versions` | Counts how many rows the group had before de-duplication. |
| `F.row_number().over(w) and filter(_rn == 1)` | Numbers the rows in each group and keeps only the first one. |
| `finish` | Sets dq_status to VALID when there are no errors, otherwise INVALID, and adds the Silver load time. |

## Step 2: Profile the raw data

Before any cleaning, the notebook shows the problems in the bank data: every distinct status value with its count, every amount that is not a plain number, and every settlement_date that is not in yyyy-MM-dd format. rlike checks text against a pattern; ~ means NOT.

| status | count |
|---|---|
| CLEARED | 31 |
| Cleared | 1 |
| PENDING | 1 |
| RETURNED | 5 |
| cleared | 1 |
| returned | 1 |

## Step 3: BANK to Silver

### 3.1 Clean and convert

```text
bank = bank_bronze.select(
    clean_code("bank_ref").alias("bank_ref"),
    to_int("payment_id").alias("payment_id"),
    to_int("claim_id").alias("claim_id"),
    to_amount("amount").alias("amount"),
    to_date_multi("settlement_date").alias("settlement_date"),
    clean_code("status").alias("status"),
    clean_text("claim_id").alias("_claim_id_raw"),
    clean_text("amount").alias("_amount_raw"),
    clean_text("settlement_date").alias("_date_raw"),
    "_source_file", "_ingested_at",
)
```

Every column is converted with the helper functions. The three _..._raw columns keep the cleaned original text so the checks can tell the difference between a value that was missing (raw is null) and a value that was present but could not be converted (raw has a value, converted is null). They are not written to the final table.

### 3.2 Add business columns

| Column | Value |
|---|---|
| `source_system` | `BANK for every row` |
| `file_date` | Date from the file name: the night the row arrived |
| `settlement_month` | `yyyy-MM from settlement_date, for monthly reporting` |
| `is_returned` | True when status is RETURNED |

### 3.3 Data quality checks

| Code | Condition |
|---|---|
| `MISSING_BANK_REF` | `bank_ref is null` |
| `MISSING_CLAIM_ID` | Claim ID was blank in the file |
| `INVALID_CLAIM_ID` | Claim ID was present but not a number (N/A) |
| `MISSING_AMOUNT` | Amount was blank |
| `INVALID_AMOUNT` | Amount was present but could not be converted |
| `NEGATIVE_AMOUNT` | Amount is less than 0 |
| `MISSING_SETTLEMENT_DATE` | Date was blank |
| `INVALID_SETTLEMENT_DATE` | Date was present but matched no format |
| `INVALID_STATUS` | Status is not CLEARED or RETURNED |

```text
dq_warnings is set to an empty list for BANK, so all three Silver tables have the same data quality columns.
```

### 3.4 Remove duplicates

```text
keep_latest(bank, "bank_ref") keeps one row per bank_ref. The exact duplicate BNK202610120013 becomes one row with record_versions = 2. BNK202610110003 (two rows on Day 1, one on Day 2) becomes the Day 2 row with status RETURNED and record_versions = 3.
```

### 3.5 Write the Silver table

```text
bank_silver.write.mode("overwrite").option("overwriteSchema", "true") \
    .saveAsTable("insurance.silver.bank_settlement")
```

| Part | What it does |
|---|---|
| `mode("overwrite")` | Replaces the table contents with the newly built result. |
| `option("overwriteSchema", "true")` | Allows the column list to change when the code adds or removes columns. |
| `saveAsTable(...)` | Saves the result as a Delta table in the insurance.silver schema. |

## Step 4: TPA to Silver

The same structure as BANK. The differences are shown below.

### Provider name standardisation

```text
provider_ref = spark.createDataFrame([
    ("MEMORIAL HERMANN",     "Memorial Hermann"),
    ("BAYLOR SCOTT & WHITE", "Baylor Scott & White"),
    ("HCA HOUSTON",          "HCA Houston"),
    ("METHODIST HOSPITAL",   "Methodist Hospital"),
    ("CARENOW URGENT CARE",  "CareNow Urgent Care"),
], ["provider_key", "provider_name_std"])
 
tpa = (tpa.join(provider_ref, on="provider_key", how="left")
          .withColumn("provider_name", F.coalesce("provider_name_std", F.initcap("provider_name_clean"))))
```

```text
provider_key is the cleaned, upper-case provider name from the file. A left join to the reference list returns the approved spelling. When a provider is not in the list, the cleaned name is used in title case and the row gets the warning UNKNOWN_PROVIDER. Title case alone would change HCA Houston to Hca Houston, which is why a reference list is used. In production the reference list is a table maintained by the business.
```

### Business columns

| Column | Value |
|---|---|
| `service_month` | `yyyy-MM from service_date` |
| `amount_not_covered` | `billed_amount - approved_amount` |
| `approval_rate` | `approved_amount / billed_amount, rounded to 4 decimals, when billed is greater than 0` |

### Additional checks

| Code | Condition |
|---|---|
| `MISSING_APPROVED_AMOUNT / INVALID_APPROVED_AMOUNT` | Approved amount blank or not a number |
| `MISSING_BILLED_AMOUNT / INVALID_BILLED_AMOUNT` | Billed amount blank or not a number |
| `NEGATIVE_AMOUNT` | Billed or approved amount less than 0 |
| `APPROVED_MORE_THAN_BILLED` | Approved amount greater than billed amount |
| `SERVICE_DATE_AFTER_FILE_DATE` | Service date later than the date the file was sent |
| `UNKNOWN_PROVIDER (warning)` | Provider not in the reference list |

```text
TPA202610120009 appears twice in the Day 2 file: first with an approved amount of -150.00, then corrected to 1275.00. Both rows have the same file date, so keep_latest keeps the row with fewer errors.
```

## Step 5: REPAIR to Silver

### Shop names

```text
F.initcap(clean_text("shop_name")) gives every word a capital first letter. caliber collision  and   precision auto body become Caliber Collision and Precision Auto Body. Shop names have no special capitalisation, so a reference list is not needed.
```

### Derived parts amount

```text
.withColumn("parts_amount",
            F.coalesce("parts_amount_received", F.col("total_amount") - F.col("labor_amount")))
```

When parts_amount is blank, it is calculated as total minus labor. The row stays valid and gets the warning PARTS_AMOUNT_DERIVED, so it is clear the value was calculated and not received from the shop.

### Additional checks

| Code | Condition |
|---|---|
| `MISSING_LABOR_AMOUNT / INVALID_LABOR_AMOUNT` | Labor amount blank or not a number |
| `INVALID_PARTS_AMOUNT` | Parts amount present but not a number |
| `MISSING_TOTAL_AMOUNT / INVALID_TOTAL_AMOUNT` | Total amount blank or not a number |
| `NEGATIVE_AMOUNT` | Any amount less than 0 |
| `TOTAL_MISMATCH` | Total not equal to labor plus parts |
| `PARTS_AMOUNT_DERIVED (warning)` | Parts amount calculated from total minus labor |
| `ZERO_AMOUNT_INVOICE (warning)` | Total amount is 0 |

## Steps 6 to 8: Checks

### Data quality summary

| source_system | rows | valid_rows | invalid_rows |
|---|---|---|---|
| BANK | 37 | 31 | 6 |
| REPAIR | 23 | 21 | 2 |
| TPA | 29 | 24 | 5 |

BANK has 37 rows from 40 Bronze rows: three rows were duplicates or older versions. TPA has 29 rows from 30: one corrected duplicate. REPAIR has 23 rows from 23.

### Rows with errors or warnings

| Partner | Reference | Status | Errors / warnings |
|---|---|---|---|
| BANK | BNK202610120005 | INVALID | MISSING_CLAIM_ID |
| BANK | BNK202610120006 | INVALID | INVALID_CLAIM_ID |
| BANK | BNK202610120007 | INVALID | NEGATIVE_AMOUNT |
| BANK | BNK202610120008 | INVALID | MISSING_AMOUNT |
| BANK | BNK202610120010 | INVALID | MISSING_SETTLEMENT_DATE |
| BANK | BNK202610120011 | INVALID | INVALID_STATUS |
| REPAIR | INV-20261011-010 | INVALID | TOTAL_MISMATCH |
| REPAIR | INV-20261012-003 | VALID | PARTS_AMOUNT_DERIVED (warning) |
| REPAIR | INV-20261012-004 | INVALID | TOTAL_MISMATCH |
| REPAIR | INV-20261012-006 | VALID | ZERO_AMOUNT_INVOICE (warning) |
| TPA | TPA202610110007 | INVALID | APPROVED_MORE_THAN_BILLED |
| TPA | TPA202610120004 | INVALID | APPROVED_MORE_THAN_BILLED |
| TPA | TPA202610120005 | INVALID | MISSING_APPROVED_AMOUNT |
| TPA | TPA202610120006 | INVALID | SERVICE_DATE_AFTER_FILE_DATE |
| TPA | TPA202610120007 | INVALID | MISSING_CLAIM_ID |

Values that were fixed and are now valid include $1,250.50 (BNK202610120002), 10/11/2026 and 11-Oct-2026 (BNK202610120003 and BNK202610120009), 4,500.00 (TPA202610120002), $620.00 (INV-20261012-002), and every mixed-case status and provider name.

### References received more than once

| bank_ref | status kept | file_date | record_versions |
|---|---|---|---|
| BNK202610110003 | RETURNED | 2026-10-12 | 3 |
| BNK202610120013 | CLEARED | 2026-10-12 | 2 |

## Not checked in Silver

Silver checks each row on its own. Claim IDs 9999 (BANK), 8888 (TPA), and 999 (REPAIR) are valid numbers, so they pass Silver. Whether those claims exist is checked by comparing with the claims data, which happens in the reconciliation and Gold stages.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `CAST_INVALID_INPUT or a date parsing error` | A plain cast or to_date was used instead of the helper functions. | Use to_int, to_amount, and to_date_multi, which return null for bad values. |
| `TABLE_OR_VIEW_NOT_FOUND for a Bronze table` | `01_bronze has not been run, or the catalog name is different.` | Run 01_bronze and check the table names under **Catalog**. |
| `NameError: clean_text is not defined` | The helper cell (Step 1) was not run after the compute started. | Run the notebook from the top, or select **Run all**. |
## Check yourself

Try to answer each question before you open it.

??? Why keep invalid rows in Silver and flag them?
Dropping rows hides problems. Flagging with dq_status and a list of failed rules lets Gold use only valid rows while operations can see every problem.
???

??? How do you choose between a duplicate and its correction in one file?
Keep the row with fewer errors, as in the lesson, and for later days keep the newest file.
???

??? Why try_cast instead of cast?
try_cast returns null for a value that cannot be converted, so one bad value becomes a flagged row and not a failed job.
???
