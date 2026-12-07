/* =====================================================================
   Retail Banking Data Platform on Microsoft Fabric
   SILVER LAYER: queries to explore what we built

   WHERE TO RUN THESE
     Workspace .......... ws-bank-dev
     Item ............... lh_silver
     Engine ............. SQL analytics endpoint (not the Lakehouse view)
     Schema ............. dbo
     Language ........... T-SQL (the same dialect as SQL Server)

   HOW TO OPEN IT
     1. Open the workspace and select the lakehouse lh_silver.
     2. At the top right, change the dropdown from Lakehouse to
        SQL analytics endpoint.
     3. Select New SQL query and paste a section below.

   TWO RULES FOR THIS EDITOR
     - Always write dbo. in front of a table name.
     - Put square brackets around any column that starts with an
       underscore, for example [_silver_loaded_at].

   WHAT SILVER IS
     Bronze keeps exactly what each source sent, mistakes included.
     Silver answers a different question: what is actually true?
     It holds one row per thing, real dates and numbers instead of text,
     codes spelled one way, JSON opened out, history preserved, and bad
     rows flagged rather than deleted.

     Silver is NOT a star schema. It keeps the shape of the business:
     a customer table, an account table, a transaction table. Gold will
     reshape it into facts and dimensions later.
   ===================================================================== */


/* =====================================================================
   SECTION 1: WHAT WE BUILT
   ===================================================================== */

-- 1.1  The 21 Silver tables
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
ORDER BY TABLE_NAME;

-- 1.2  The columns of one table, so you can see the types Silver gave it.
--      In Bronze every one of these was text.
SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'transactions'
ORDER BY ORDINAL_POSITION;

-- 1.3  Row counts for the main tables
SELECT 'customers' AS table_name, COUNT(*) AS rows FROM dbo.customers
UNION ALL SELECT 'accounts',           COUNT(*) FROM dbo.accounts
UNION ALL SELECT 'cards',              COUNT(*) FROM dbo.cards
UNION ALL SELECT 'transactions',       COUNT(*) FROM dbo.transactions
UNION ALL SELECT 'loans',              COUNT(*) FROM dbo.loans
UNION ALL SELECT 'bureau_scores',      COUNT(*) FROM dbo.bureau_scores
UNION ALL SELECT 'crm_complaints',     COUNT(*) FROM dbo.crm_complaints
UNION ALL SELECT 'branch_targets',     COUNT(*) FROM dbo.branch_targets
ORDER BY rows DESC;


/* =====================================================================
   SECTION 2: WHAT SILVER FIXED
   Run the Bronze version first where shown, then the Silver one.
   ===================================================================== */

-- 2.1  THE DUPLICATES
--      Bronze is append only, so a full table is copied on every run.
--      Run this against lh_bronze:
--          SELECT COUNT(*) FROM dbo.branches;     -- 50 times the number of runs
--      Then run this against lh_silver:
SELECT COUNT(*) AS silver_branches FROM dbo.branches;    -- always 50

-- 2.2  THE MIXED CASE CODES
--      In Bronze this returns about ten bands, because the bureau writes
--      Excellent and EXCELLENT as if they were different things.
SELECT score_band, COUNT(*) AS rows
FROM dbo.bureau_scores
GROUP BY score_band
ORDER BY rows DESC;                                      -- five clean bands

-- 2.3  THE SAME PROBLEM AT THE CRM
--      In Bronze this returns fifteen categories: Card, CARD, card,
--      Digital Banking, digital banking, DIGITAL_BANKING and so on.
SELECT category, COUNT(*) AS rows
FROM dbo.crm_complaints
GROUP BY category
ORDER BY rows DESC;                                      -- five clean categories

-- 2.4  THE TWO DATE FORMATS
--      Two of the twelve bureau files write 03/04/2026 instead of
--      2026-04-03. Silver tried both formats, so no date was lost.
SELECT COUNT(*)                                    AS rows,
       SUM(CASE WHEN generated_on IS NULL THEN 1 ELSE 0 END) AS unparsed_dates,
       MIN(generated_on)                           AS earliest,
       MAX(generated_on)                           AS latest
FROM dbo.bureau_scores;                                  -- unparsed_dates = 0

-- 2.5  THE TEXT IN A NUMBER COLUMN
--      The bureau writes NH when a customer has no credit history.
--      Silver keeps the original text and flags the row, rather than
--      turning the whole column into nulls.
SELECT credit_score_raw, COUNT(*) AS rows
FROM dbo.bureau_scores
WHERE credit_score IS NULL
GROUP BY credit_score_raw;

-- 2.6  THE JSON THAT BECAME COLUMNS
--      In Bronze, resolution was the text {"code":"REFUNDED",...}
SELECT TOP 5
       complaint_id, category, status,
       resolution_code, compensation_inr, resolution_hours
FROM dbo.crm_complaints
WHERE resolution_code IS NOT NULL;


/* =====================================================================
   SECTION 3: JOINS THAT ONLY WORK BECAUSE OF SILVER
   ===================================================================== */

-- 3.1  TRANSACTIONS BY BRANCH, THREE TABLES DEEP
--      is_countable excludes reversed payments.
--      signed_amount makes a debit negative, so the sum is a net figure.
SELECT b.region, b.city,
       COUNT(*)                        AS txns,
       ROUND(SUM(t.signed_amount), 0)  AS net_amount
FROM dbo.transactions t
JOIN dbo.accounts a ON a.account_id = t.account_id
JOIN dbo.branches b ON b.branch_id  = a.branch_id
WHERE t.is_countable
GROUP BY b.region, b.city
ORDER BY txns DESC;

-- 3.2  WHY REVERSALS MATTER
--      5,008 transactions were reversed. None of them may count.
SELECT status,
       COUNT(*)                                        AS rows,
       SUM(CASE WHEN is_countable THEN 1 ELSE 0 END)   AS countable
FROM dbo.transactions
GROUP BY status;

-- 3.3  THE JOINT ACCOUNT PROBLEM
--      40,000 holder rows cover 35,000 accounts, so some accounts have
--      two holders. Add the allocation factors and you get the number of
--      accounts, not the number of holders. That is how we avoid
--      counting the same balance twice.
SELECT is_joint,
       COUNT(*)                   AS holder_rows,
       SUM(allocation_factor)     AS summed_factors
FROM dbo.account_holders
GROUP BY is_joint;

-- 3.4  CUSTOMER 360, FOUR SOURCES IN ONE ROW
--      Core banking, the address history, the credit bureau and the CRM.
--      The partners join on customer_number, because an outside system
--      never knows our internal customer_id.
SELECT TOP 20
       c.customer_number, c.customer_name, c.customer_segment,
       addr.city            AS current_city,
       bur.credit_score, bur.score_band,
       cmp.complaints
FROM dbo.customers c
LEFT JOIN dbo.customer_addresses addr
       ON addr.customer_id = c.customer_id AND addr.is_current = 1
LEFT JOIN dbo.bureau_scores bur
       ON bur.customer_ref = c.customer_number
      AND bur.report_month = '2026-09'
LEFT JOIN (SELECT customer_ref, COUNT(*) AS complaints
           FROM dbo.crm_complaints
           GROUP BY customer_ref) cmp
       ON cmp.customer_ref = c.customer_number
ORDER BY bur.credit_score DESC;

-- 3.5  THE LOAN BOOK
SELECT l.loan_status,
       COUNT(*)                              AS loans,
       ROUND(SUM(l.outstanding_principal), 0) AS outstanding,
       ROUND(AVG(l.repaid_pct), 1)            AS avg_repaid_pct
FROM dbo.loans l
GROUP BY l.loan_status
ORDER BY loans DESC;

-- 3.6  OVERDUE INSTALMENTS BY BRANCH
SELECT b.branch_name,
       COUNT(*)                  AS overdue_instalments,
       ROUND(SUM(r.shortfall), 0) AS amount_short
FROM dbo.loan_repayments r
JOIN dbo.loans    l ON l.loan_id   = r.loan_id
JOIN dbo.branches b ON b.branch_id = l.branch_id
WHERE r.is_overdue = 1
GROUP BY b.branch_name
ORDER BY overdue_instalments DESC;

-- 3.7  FOREIGN CURRENCY PAYMENTS AND THE FX JOIN
--      Many rates will be null until the FX history is loaded. That is
--      honest, and it shows why the history load matters.
SELECT TOP 10
       t.transaction_id, t.txn_date, t.original_currency,
       t.original_amount, t.amount AS inr_amount, f.inr_per_unit
FROM dbo.transactions t
LEFT JOIN dbo.fx_rates f
       ON f.rate_date     = t.txn_date
      AND f.currency_code = t.original_currency
WHERE t.is_foreign_currency = 1
ORDER BY t.txn_date DESC;

-- 3.8  COMPLAINTS BY CATEGORY AND TEAM
SELECT category, assigned_team,
       COUNT(*)                        AS complaints,
       ROUND(AVG(resolution_hours), 1) AS avg_hours_to_resolve
FROM dbo.crm_complaints
WHERE is_resolved = 1
GROUP BY category, assigned_team
ORDER BY complaints DESC;

-- 3.9  TARGETS AGAINST A REAL CALENDAR
--      The workbook had a column per month with no year. Silver worked
--      out that April belongs to the first year of the financial year
--      and January to the second.
SELECT fiscal_year, metric_code,
       COUNT(*)                   AS rows,
       MIN(target_month_start)    AS first_month,
       MAX(target_month_start)    AS last_month,
       ROUND(SUM(target_value), 0) AS total_target
FROM dbo.branch_targets
GROUP BY fiscal_year, metric_code
ORDER BY fiscal_year, metric_code;


/* =====================================================================
   SECTION 4: HISTORY, THE PART A SOURCE SYSTEM CANNOT DO
   ===================================================================== */

-- 4.1  THE ADDRESS HISTORY, WHICH CAME FROM THE SOURCE
--      20,000 current addresses and 4,000 old ones. We kept the old ones
--      on purpose: a report on last year's lending by city must still
--      say the city the customer lived in then.
SELECT is_current, COUNT(*) AS rows
FROM dbo.customer_addresses
GROUP BY is_current;

-- 4.2  THE SEGMENT HISTORY, WHICH WE BUILT OURSELVES
--      Nothing in the source records when a customer changed segment.
--      Bronze kept every version of the row, so Silver turned those
--      versions into periods. This is Slowly Changing Dimension Type 2.
SELECT TOP 20
       customer_id, customer_segment, valid_from, valid_to,
       is_current, version_no
FROM dbo.customer_segment_history
WHERE customer_id IN (SELECT customer_id
                      FROM dbo.customer_segment_history
                      WHERE version_no > 1)
ORDER BY customer_id, version_no;

-- 4.3  THE POINT IN TIME QUESTION
--      What did our customer base look like on 30 June?
--      The source system cannot answer this. It only knows today.
SELECT customer_segment, COUNT(*) AS customers
FROM dbo.customer_segment_history
WHERE '2026-06-30' BETWEEN valid_from AND valid_to
GROUP BY customer_segment
ORDER BY customers DESC;

-- 4.4  THE SAME QUESTION TODAY, FOR COMPARISON
SELECT customer_segment, COUNT(*) AS customers
FROM dbo.customer_segment_history
WHERE is_current = 1
GROUP BY customer_segment
ORDER BY customers DESC;


/* =====================================================================
   SECTION 5: DATA QUALITY
   Silver does not delete bad rows. It marks them. A deleted row cannot
   be investigated, and a hidden problem only gets worse.
   ===================================================================== */

-- 5.1  EVERY CHECK, IN ONE PLACE
--      Built by nb_silver_07_dq_summary. The zeros matter as much as the
--      hits: they prove the core banking data is sound.
SELECT table_name, issue_code, issue_rows, total_rows, issue_pct
FROM dbo.dq_summary
ORDER BY issue_rows DESC;

-- 5.2  THE 21 COMPLAINTS CLOSED BEFORE THEY WERE OPENED
--      This is a process problem at the CRM, not a data problem at our
--      end. Nobody would find it by hand in 6,000 records.
SELECT complaint_id, opened_at, resolved_at, status, assigned_team
FROM dbo.crm_complaints
WHERE dq_resolved_before_opened = 1
ORDER BY opened_at;

-- 5.3  COMPLAINTS WITH NO CUSTOMER, WHICH CAN NEVER BE LINKED
SELECT COUNT(*) AS complaints_without_customer
FROM dbo.crm_complaints
WHERE dq_customer_ref_missing = 1;

-- 5.4  BUREAU ROWS FOR PEOPLE WHO ARE NOT OUR CUSTOMERS
--      The bureau file carries about 420 references we cannot match.
--      Silver keeps them, and the join simply finds nothing.
SELECT COUNT(DISTINCT b.customer_ref) AS unmatched_customer_refs
FROM dbo.bureau_scores b
LEFT JOIN dbo.customers c ON c.customer_number = b.customer_ref
WHERE c.customer_id IS NULL;


/* =====================================================================
   SECTION 6: HOW THE TABLES JOIN
   Keep this as a reference when writing your own queries.

     customers          customer_id       is the key
       customer_addresses  .customer_id
       customer_segment_history .customer_id
       account_holders     .customer_id
       cards               .customer_id
       loans               .customer_id
       loan_applications   .customer_id
       bureau_scores       .customer_ref  joins to customers.customer_number
       crm_complaints      .customer_ref  joins to customers.customer_number

     accounts           account_id        is the key
       transactions        .account_id
       account_holders     .account_id
       cards               .account_id
       accounts            .branch_id  -> branches.branch_id
       accounts            .product_id -> products.product_id

     transactions       transaction_id    is the key
       transactions        .merchant_id -> merchants.merchant_id
       transactions        .card_id     -> cards.card_id
       transactions        .original_currency + txn_date -> fx_rates

     merchants          merchant_id       is the key
       merchants           .mcc_code    -> merchant_categories.mcc_code

     loans              loan_id           is the key
       loan_repayments     .loan_id
       loans               .application_id -> loan_applications.application_id

     branches           branch_id         is the key
       employees           .branch_id
       branch_targets      .branch_code -> branches.branch_code

     Three columns to remember on transactions:
       is_countable         true only when the status is POSTED
       signed_amount        a debit is negative, a credit is positive
       is_foreign_currency  true when the payment was made abroad

     One column to remember on account_holders:
       allocation_factor    1 for a sole account, 0.5 for two holders
   ===================================================================== */
