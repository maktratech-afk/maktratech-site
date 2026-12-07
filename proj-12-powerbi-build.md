---
title: Power BI report build sheet: measures, tidy model and four report pages
tag: Project
date: 2026-12-07
summary: Create the DAX measures, tidy the model for business users, then build the report page by page.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Gold 2 done: the semantic model `sm_bank_gold` exists with the six transaction relationships
- Basic familiarity with the Power BI report canvas (drag a field onto a visual)
- No DAX experience is needed. Every measure is given to you with an explanation

**Build sheet for `sm_bank_gold`**

Retail Banking Data Platform on Microsoft Fabric

## Where this runs

| Item | Value |
|---|---|
| Workspace | `ws-bank-dev` |
| Semantic model | `sm_bank_gold` (Direct Lake on SQL, over `wh_gold`) |
| Report designer | Open the model, then **New report** on the Home ribbon |
| Save the report into | the `04_serving` folder |

Everything is built in the browser. There is no file to publish, because the
report is created in the workspace and is live from the moment you save it.

## Step 0: Finish the relationships first

The transaction star is done: six dimensions joined to `fct_transaction`.
Pages 3 and 4 of this report use the loan, complaint and bureau facts, so
those four relationships are needed too.

Open the model, select **Manage relationships** > **+ New relationship**, and
create each one as **One to many (1:\*)**, **Single** cross-filter, with
**Assume referential integrity** ticked.

| # | From table | Column | To table | Column |
|---|---|---|---|---|
| 7 | `dim_customer` | `customer_sk` | `fct_loan` | `customer_sk` |
| 8 | `dim_branch` | `branch_sk` | `fct_loan` | `branch_sk` |
| 9 | `dim_customer` | `customer_sk` | `fct_complaint` | `customer_sk` |
| 10 | `dim_customer` | `customer_sk` | `fct_bureau_score` | `customer_sk` |

**Say this when you finish number 10:** four different facts, all joined to the
same `dim_customer`. That is a conformed dimension. Pick a customer segment and
the transactions, loans, complaints and credit scores all filter together. One
star became a galaxy.

### The date relationships we are not creating

`fct_loan` has three date keys: applied, disbursed and matures. A dimension can
have only one **active** relationship to a table, so if you create all three,
Power BI makes two of them inactive and greys out the lines.

Leave them for now. The measures below work without them. If you want to show
role-playing dimensions later, the clean fix is a second copy of the date
dimension, usually called `dim_date_disbursed`.

## Step 1: Create the measures

**Why this step matters more than any visual.** Right now an analyst can drag
`amount` onto a chart and sum it. That number is wrong: it includes the 5,008
reversed transactions. Nothing stops them, and nothing tells them.

A measure fixes the definition in one place. Drag **Net Amount** and the
countable filter is already inside it. Nobody can get it wrong, because there is
only one way to get it.

**How to create one:** in the model view, select the table named in the first
column, then **New measure** on the Home ribbon. Paste the DAX, press Enter.

### Transaction measures (store these in `fct_transaction`)

```dax
Transactions = CALCULATE ( COUNTROWS ( fct_transaction ), fct_transaction[is_countable] = TRUE )
```
How many transactions actually happened. Reversed ones are excluded.

```dax
Net Amount = CALCULATE ( SUM ( fct_transaction[signed_amount] ), fct_transaction[is_countable] = TRUE )
```
Money in minus money out. A debit is already negative in `signed_amount`, so
this is a true net figure.

```dax
Money In = CALCULATE ( SUM ( fct_transaction[amount] ), fct_transaction[is_countable] = TRUE, fct_transaction[debit_credit] = "C" )
```

```dax
Money Out = CALCULATE ( SUM ( fct_transaction[amount] ), fct_transaction[is_countable] = TRUE, fct_transaction[debit_credit] = "D" )
```

```dax
Average Transaction Value = DIVIDE ( [Money Out], [Transactions] )
```
`DIVIDE` instead of `/` because it returns blank rather than an error when the
denominator is zero.

```dax
Card Spend = CALCULATE ( SUM ( fct_transaction[amount] ), fct_transaction[is_countable] = TRUE, fct_transaction[is_card_txn] = TRUE )
```

```dax
Reversed Transactions = CALCULATE ( COUNTROWS ( fct_transaction ), fct_transaction[status] = "REVERSED" )
```
Worth putting on a card. It is the number that proves why `is_countable` exists.

```dax
Active Customers = DISTINCTCOUNT ( fct_transaction[customer_sk] )
```
Customers who actually transacted, not customers on the books.

### Loan measures (store these in `fct_loan`)

```dax
Loans = COUNTROWS ( fct_loan )
```

```dax
Loan Book = SUM ( fct_loan[outstanding_principal] )
```
What the bank is still owed.

```dax
Disbursed Amount = SUM ( fct_loan[principal_amount] )
```

```dax
NPA Loans = CALCULATE ( COUNTROWS ( fct_loan ), fct_loan[is_npa] = TRUE )
```

```dax
NPA Rate = DIVIDE ( [NPA Loans], [Loans] )
```
Format as a percentage. This is the number a credit committee opens with.

```dax
Avg Days to Decision = AVERAGE ( fct_loan[days_to_decision] )
```

### Complaint measures (store these in `fct_complaint`)

```dax
Complaints = COUNTROWS ( fct_complaint )
```

```dax
Resolved Complaints = CALCULATE ( COUNTROWS ( fct_complaint ), fct_complaint[is_resolved] = TRUE )
```

```dax
Resolution Rate = DIVIDE ( [Resolved Complaints], [Complaints] )
```

```dax
Avg Resolution Hours = AVERAGE ( fct_complaint[resolution_hours] )
```

```dax
Compensation Paid = SUM ( fct_complaint[compensation_inr] )
```

### Credit bureau measures (store these in `fct_bureau_score`)

```dax
Avg Credit Score = AVERAGE ( fct_bureau_score[credit_score] )
```
Rows where the bureau sent `NH` are already null, so they do not drag the
average down. That is the Silver cleaning paying off inside a DAX measure.

```dax
Customers Scored = DISTINCTCOUNT ( fct_bureau_score[customer_sk] )
```

### Formatting

Select each measure and set its format on the ribbon:

| Measures | Format |
|---|---|
| Net Amount, Money In, Money Out, Card Spend, Loan Book, Disbursed Amount, Compensation Paid, Average Transaction Value | Currency, 0 decimals |
| NPA Rate, Resolution Rate | Percentage, 1 decimal |
| Avg Credit Score, Avg Days to Decision, Avg Resolution Hours | Whole number or 1 decimal |

## Step 2: Tidy the model for business users

**Why.** A business user should see a short list of plain-English fields, not
40 technical columns. Everything you hide is one less thing to explain.

### Hide every surrogate key

In the model view, right-click each of these and select **Hide in report view**:

- Every column ending in `_sk`, in every table
- Every column ending in `_id`, except where a user genuinely needs it
- In `dim_customer`: `valid_from`, `valid_to`, `version_no`
- In `fct_transaction`: `signed_amount`, `is_countable`, `transaction_id`

Hide `signed_amount` and `is_countable` because the measures already use them.
If a user can reach them directly, they can build a wrong number.

### Rename tables to business language

| Technical name | Rename to |
|---|---|
| `fct_transaction` | Transactions |
| `fct_loan` | Loans |
| `fct_complaint` | Complaints |
| `fct_bureau_score` | Credit Scores |
| `dim_customer` | Customer |
| `dim_account` | Account |
| `dim_branch` | Branch |
| `dim_product` | Product |
| `dim_merchant` | Merchant |
| `dim_date` | Calendar |

Rename columns the same way: `customer_segment` becomes Segment,
`category_group` becomes Merchant Category, `year_month` becomes Month.

### Mark the date table

Select **Calendar**, then **Mark as date table** on the ribbon, and choose
`full_date`. Power BI needs this before any time intelligence works. Without it,
a measure such as year-to-date silently gives the wrong answer.

### Sort the month names

Select `month_name`, then **Sort by column** > `month_no`. Without this,
April comes before January because the list is alphabetical.

## Step 3: Page 1, Executive Overview

**Who it is for:** a branch network head who has two minutes.

**Create the page.** On the Home ribbon select **New report**, then rename
Page 1 to `Overview`.

| Visual | Type | Fields |
|---|---|---|
| KPI row | 4 **Card** visuals | Net Amount, Transactions, Active Customers, Loan Book |
| Monthly trend | **Line chart** | X-axis: Calendar[Month]. Y-axis: Money In, Money Out |
| By region | **Clustered bar chart** | Y-axis: Branch[region]. X-axis: Net Amount |
| By channel | **Donut chart** | Legend: Transactions[channel]. Values: Transactions |
| Year slicer | **Slicer** | Calendar[fiscal_year] |
| Segment slicer | **Slicer** | Customer[Segment] |

**Arrange it:** cards across the top, the trend line below them at full width,
then the bar and donut side by side, with the slicers down the right edge.

**What to say:** every visual on this page came from one fact table and the
dimensions around it. Click a region in the bar chart and everything else
filters, because they all reach the fact through the same relationships. We
never wrote a join.

## Step 4: Page 2, Customer 360

**Who it is for:** a relationship manager with one customer in front of them.

Rename the page to `Customer 360`.

| Visual | Type | Fields |
|---|---|---|
| Customer search | **Slicer** | Customer[customer_number]. Set the slicer style to **Dropdown** with search |
| Profile | **Table** | Customer[customer_name], Customer[Segment], Customer[occupation], Customer[kyc_status], Customer[customer_since] |
| Their KPIs | 4 **Card** visuals | Net Amount, Transactions, Loan Book, Complaints |
| Spending pattern | **Column chart** | X-axis: Merchant[Merchant Category]. Y-axis: Card Spend |
| Credit score trend | **Line chart** | X-axis: Credit Scores[report_month]. Y-axis: Avg Credit Score |
| Their complaints | **Table** | Complaints[complaint_id], Complaints[category], Complaints[status], Avg Resolution Hours |

**What to say, and this is the moment to make:** four different systems are on
this page. Transactions from the core banking database. Loans from the same
place. Complaints from the CRM. Credit scores from the bureau. Three of them do
not know our customer ID, and two of them send JSON.

Pick one customer and all four filter together, because every fact joins to the
same customer dimension. That is a conformed dimension doing its job, and it is
the reason we spent a day on surrogate keys.

## Step 5: Page 3, Branch Performance

**Who it is for:** a regional manager comparing branches.

Rename the page to `Branches`.

| Visual | Type | Fields |
|---|---|---|
| Branch table | **Table** | Branch[branch_name], Branch[city], Net Amount, Transactions, Loan Book, NPA Rate |
| Top branches | **Bar chart** | Y-axis: Branch[branch_name]. X-axis: Net Amount. Filter to Top 10 by Net Amount |
| Region split | **Treemap** | Group: Branch[region]. Values: Net Amount |
| Product mix | **Stacked column chart** | X-axis: Branch[region]. Y-axis: Net Amount. Legend: Product[product_category] |
| Region slicer | **Slicer** | Branch[region] |

**Conditional formatting on the table:** select the table, open the formatting
pane, find **Cell elements**, and put a data bar on Net Amount and a colour
scale on NPA Rate, red for high.

**What to say:** this table mixes two different facts. Net Amount comes from
transactions, NPA Rate from loans, and they sit in the same row because both
join to the branch dimension. In a report built straight on the source system,
that single table would be a painful query.

## Step 6: Page 4, Risk and Service

**Who it is for:** a credit committee and a head of service quality.

Rename the page to `Risk and Service`.

| Visual | Type | Fields |
|---|---|---|
| Risk KPIs | 3 **Card** visuals | NPA Rate, Loan Book, Avg Credit Score |
| Loans by status | **Column chart** | X-axis: Loans[loan_status]. Y-axis: Loans |
| Score band and NPA | **Combo chart** | X-axis: Credit Scores[score_band]. Columns: Customers Scored. Line: NPA Rate |
| Complaints by category | **Bar chart** | Y-axis: Complaints[category]. X-axis: Complaints |
| Resolution speed | **Column chart** | X-axis: Complaints[assigned_team]. Y-axis: Avg Resolution Hours |
| Service KPIs | 2 **Card** visuals | Resolution Rate, Compensation Paid |

**The combo chart is the one to talk about.** Credit score bands come from the
bureau. NPA rate comes from the bank's own loan book. Two unrelated systems on
one chart, and if the line slopes down as the bands improve, the bureau's score
is predicting our defaults. That is a real finding, and it only exists because
both facts share a customer dimension.

**On the complaints bar chart:** point out there are five clean categories.
In Bronze there were fifteen, because the CRM wrote Card, CARD and card. This
chart would have been unreadable without Silver.

## Step 7: Save and share

1. Select **Save** at the top. Name it `rpt_bank_analytics`.
2. Save it into the `04_serving` folder.
3. The report is live immediately. There is no publish step, because it was
   built in the workspace rather than on a laptop.

**To give it to business users properly**, create a Power BI app: in the
workspace, select **Create app**, pick the report, and publish. The app is the
last box in the architecture diagram, and it is how business users get a clean
front door without access to the workspace itself.

## What to say at the end of the session

Three layers, three questions, and now a fourth.

| Layer | Question |
|---|---|
| Bronze | What did the source send us? |
| Silver | What is actually true? |
| Gold | What does the business want to see? |
| Semantic model and report | How does a person who has never met us get the right answer? |

The report took an hour. It took an hour because everything underneath it was
already right: one row per customer, reversals excluded, codes spelled one way,
history preserved, surrogate keys in place, relationships defined once.

A report built straight on the source system would take the same hour and be
wrong in ways nobody would notice for six months.

## Common problems

| Problem | Cause | Fix |
|---|---|---|
| A measure returns blank everywhere | The measure is stored in the wrong table | Delete it and recreate it in the table named in Step 1 |
| A visual shows the same number in every row | The relationship for that dimension is missing or inactive | Check **Manage relationships** |
| Months sort alphabetically | `month_name` has no sort column | Select it and set **Sort by column** to `month_no` |
| Time intelligence gives odd answers | The date table is not marked | Select Calendar and use **Mark as date table** on `full_date` |
| Totals look too high | A user dragged `amount` instead of the measure | Hide the raw columns, as in Step 2 |
| A field is missing from the pane | It is hidden | Turn on **View hidden** in the Data pane |
