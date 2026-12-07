---
title: Gold 1: the star schema in a Fabric Warehouse
tag: Project
date: 2026-12-07
summary: See why Silver is awkward to query, learn surrogate keys, then build the 12 Gold tables with one script.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- The Silver layer built: 21 tables in `lh_silver`
- The Warehouse `wh_gold` in `ws-bank-dev`
- [Gold_Layer_Build.sql](https://maktratech.com/project/Gold_Layer_Build.sql) downloaded (it builds every Gold table)
- Comfort with SQL JOIN and GROUP BY

## Overview

Three layers, three questions. Bronze answered "what did the source send us?" Silver answered "what is actually true?" Gold answers "what does the business want to see?"

Silver keeps the shape of the source system: a customer table, an account table, a transaction table. That is correct but awkward to query. Asking for card spend by city needs three tables and two joins, and the analyst has to know that a transaction reaches a branch through the account.

Gold reshapes the same facts into a star schema: measurements in the middle, descriptions around the edge. Then four different doors open onto it, and this lab builds all of them.

| Part | What you build | Why it matters |
|---|---|---|
| 1 | The Gold star schema in wh_gold | One join instead of four, and history that holds still |
| 2 | The semantic model sm_bank_gold | One definition of every number |
| 3 | A Power BI report and Excel | What a business user actually touches |
| 4 | The real-time card stream | Seconds instead of hours, for fraud |
| 5 | A Fabric data agent | Plain English questions over the whole platform |

![Four ways into the same star schema](img/gd-1.png)
## Part 1: The Gold star schema

### Step 1: See the problem first

Start with a query that works, so you see why we would change anything at all.

**Where:** lh_silver, switched to the **SQL analytics endpoint**, then **New SQL query**.

```sql
SELECT b.region, b.city, COUNT(*) AS txns,
       ROUND(SUM(t.signed_amount), 0) AS net_amount
FROM dbo.transactions t
JOIN dbo.accounts a ON a.account_id = t.account_id
JOIN dbo.branches b ON b.branch_id = a.branch_id
WHERE t.is_countable = 1
GROUP BY b.region, b.city
ORDER BY txns DESC;
```

> Tip: "This works and the answer is right. But look at the cost: three tables, two joins, and you had to know that a transaction reaches a branch through the account. Now imagine a branch manager wanting this in Power BI. They do not know our table structure, and they should not have to."

Then ask the harder question: "What segment was this customer in when they made that transaction?" In Silver that means joining to the segment history and comparing the transaction date to valid_from and valid_to. Most analysts will get it wrong.

Note that T-SQL needs is_countable = 1 rather than a bare boolean. Every is_ and dq_ column in this layer is a bit column, so it always needs = 1 or = 0 in the SQL endpoint.

### Step 2: The one idea to explain first, surrogate keys

Explain this before any code, because it decides every design choice that follows.

"In Silver a customer is customer_id 4821. That is the bank’s own key, called a natural key. In Gold we add our own, customer_sk, which is simply 1, 2, 3 counting up. That is a surrogate key."

Pause here and ask yourself why we would invent a second key when one already exists. Try to answer before you read on.

| Reason | Example |
|---|---|
| History needs it | Customer 4821 was MASS and is now AFFLUENT. That is two rows in dim_customer, both with customer_id 4821, so it cannot be the key |
| Sources disagree | The bureau calls the same person C10004821. Gold uses one key internally whatever the sources call them |
| Keys change | A source migration renumbers customers one day. The surrogate key does not move |
| Speed | An integer joins faster than text across a million rows |

**The reason that matters most**, and the one to dwell on:

![A fact points at a customer as they were, not as they are](img/gd-2.png)

"A customer spent money in March, when they were MASS. They are AFFLUENT today. A report on spend by segment in March must say MASS. If the fact stored customer_id it would say AFFLUENT, which is wrong. Because it stores customer_sk, pointing at the version current in March, it says MASS."

"A fact does not point at a customer. It points at a customer as they were at that moment. That is what the SCD Type 2 history we built in Silver is for."

### Step 3: Run the build script

Everything in Gold is built by one script, so you see the whole schema appear at once rather than statement by statement.

- Open wh_gold from the 01_storage folder.
- Select **New SQL query**.

- Paste the whole of Gold_Layer_Build.sql and select **Run**.
- It takes a few minutes, almost all of it on the transactions fact, which moves about a million rows.

The script drops and rebuilds every Gold table, so it is safe to run again as often as you like. Every statement has a comment block above it explaining what the table is and why it exists, so you can read them as it runs.

**A Warehouse is not SQL Server.** It runs queries distributed, so some familiar T-SQL does not work. Generating rows from sys.columns in a FROM clause fails with "The query references an object that is not supported in distributed processing mode". That is why dim_date is copied from Silver rather than generated here.

### Step 4: What the script built

Twelve tables: six dimensions, one bridge and five facts.

![The galaxy schema: four facts sharing conformed dimensions](img/gd-3.png)

**The three kinds of fact table**, which is the main new idea in this lesson:

| Kind | Example here | One row per |
|---|---|---|
| Transactional | `fct_transaction, fct_complaint` | Event, as it happens, never updated |
| Periodic snapshot | `fct_bureau_score, fct_account_balance` | Thing per period, whether anything changed or not |
| Accumulating snapshot | `fct_loan` | Process, updated as it moves through its milestones |

**Why `fct_loan` has three date keys.** A loan is not an event, it is a process: applied, decided, disbursed, matured. Each milestone gets its own date key, and all three point at the same dim_date. A report can ask for loans applied for in March or loans maturing in March from the same table. That is called role playing: one dimension playing several roles.

**Why `dim_merchant` folds in the category.** Silver had merchants and merchant_categories as two tables, which is correct and normalised. Gold flattens them into one dimension so a report gets the category group without a second join. Silver normalises so the data is correct; Gold denormalises so the queries are simple.

**The bridge table.** 40,000 holder rows cover about 35,000 accounts, so some are joint. If a report gives both holders the full balance, the bank’s total doubles. allocation_factor is 1 for a sole account and 0.5 for two holders, so the parts add back up to the whole.

### Step 5: Read the validation results

Section 10 of the script runs six checks. Read the output rather than just glancing at it, because the numbers are the proof.

| Check | What it asks | What right looks like |
|---|---|---|
| 10.1 | Did everything get built? | 12 tables, counts close to the expected list |
| 10.2 | Any orphans? | Zeros, except the complaints and bureau rows with no customer |
| 10.3 | Does Gold agree with Silver? | Matching row counts |
| 10.4 | Do the money totals match? | Identical to the rupee |
| 10.5 | Is the SCD2 history intact? | `current_rows equals real_customers` |
| 10.6 | Does the bridge stop double counting? | `summed_factors equals accounts, not bridge_rows` |

The lab build returned 1,023,735 transaction rows with no orphans and 1,018,727 countable, which is 5,008 reversals excluded. dim_customer held 20,003 rows for 20,001 customers, so two had changed segment.

**Check 10.6 is the one to explain.** "Add up the allocation factors and you get the number of accounts, not the number of holder rows. That is the proof that a joint balance will never be counted twice."

### Step 6: Show what Gold made possible

Section 11 of the script holds seven queries. Run them one at a time.

**Start with the same question from Step 1**, now one join instead of three tables:

```sql
SELECT b.region, b.city, COUNT(*) AS txns, SUM(f.signed_amount) AS net_amount
FROM dbo.fct_transaction f
JOIN dbo.dim_branch b ON b.branch_sk = f.branch_sk
WHERE f.is_countable = 1
GROUP BY b.region, b.city
ORDER BY txns DESC;
```

**Then the question that was awkward before.** The segment is the one the customer held at the time, because the fact points at that version of them.

```sql
SELECT c.customer_segment, m.category_group,
       COUNT(*) AS txns, SUM(f.amount) AS spend
FROM dbo.fct_transaction f
JOIN dbo.dim_customer c ON c.customer_sk = f.customer_sk
JOIN dbo.dim_merchant m ON m.merchant_sk = f.merchant_sk
WHERE f.is_countable = 1 AND f.is_card_txn = 1
GROUP BY c.customer_segment, m.category_group
ORDER BY spend DESC;
```

**End on query 11.5**, which compares customers who have complained with those who have not. Two different facts from two different source systems, joined through one customer dimension. That is a conformed dimension, and it is the whole reason for a galaxy schema rather than separate stars.
