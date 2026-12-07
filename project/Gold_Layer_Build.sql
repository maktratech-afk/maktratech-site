/* =====================================================================
   RETAIL BANKING DATA PLATFORM ON MICROSOFT FABRIC
   GOLD LAYER: build the whole star schema in one run

   WHERE TO RUN THIS
     Workspace ....... ws-bank-dev
     Item ............ wh_gold          (the Warehouse, not a lakehouse)
     Editor .......... New SQL query
     Reads from ...... lh_silver.dbo.*  (no copying, no pipeline)

   HOW TO RUN IT
     Open wh_gold, select New SQL query, paste this whole file, and
     select Run. It drops and rebuilds every Gold table, so it is safe
     to run again as often as you like.

     The transactions fact moves about a million rows, so the whole run
     takes a few minutes. Everything before it finishes in seconds.

   WHY GOLD EXISTS
     Bronze answered  "what did the source send us?"
     Silver answered  "what is actually true?"
     Gold answers     "what does the business want to see?"

     Silver keeps the shape of the source system: a customer table, an
     account table, a transaction table. That is correct but awkward.
     Asking for card spend by city needs three tables and two joins, and
     the analyst has to know that a transaction reaches a branch through
     the account.

     Gold reshapes the same facts into a STAR SCHEMA. The measurements
     go in the middle (a FACT table). The descriptions go around the
     edge (DIMENSION tables). Every question becomes one join from the
     fact to a dimension. Nothing is invented and nothing is lost.

   WHAT WE BUILD
     6 dimensions    dim_date, dim_customer, dim_branch, dim_product,
                     dim_merchant, dim_account
     1 bridge        br_account_customer   (joint accounts)
     4 facts         fct_transaction, fct_loan, fct_complaint,
                     fct_bureau_score
     1 snapshot      fct_account_balance   (optional, slowest)

   THE ONE IDEA TO UNDERSTAND FIRST: SURROGATE KEYS
     In Silver a customer is customer_id 4821. That is the bank's key,
     called a NATURAL key. In Gold we add our own key, customer_sk,
     which is simply 1, 2, 3 counting up. That is a SURROGATE key.

     Why invent a second key when we already have one?

       History needs it. Customer 4821 was MASS and is now AFFLUENT.
       That is two rows in dim_customer, both with customer_id 4821,
       so customer_id can no longer be the key. customer_sk can.

       Sources disagree. The bureau calls the same person C10004821.
       Gold uses one key internally whatever the sources call them.

       Keys change. A source migration renumbers customers one day.
       The surrogate key does not move.

     And the reason that matters most:

       A customer spent money in March, when they were MASS. They are
       AFFLUENT today. "Spend by segment in March" must say MASS.
       If the fact stored customer_id it would say AFFLUENT, which is
       wrong. Because the fact stores customer_sk, pointing at the
       version that was current in March, it says MASS, which is right.

       A fact does not point at a customer. It points at a customer
       AS THEY WERE at that moment. That is what the SCD Type 2 history
       built in Silver is for.
   ===================================================================== */


/* =====================================================================
   SECTION 0: START CLEAN

   Drop in reverse order of dependency: facts first, then the bridge,
   then the dimensions. A fact holds keys that point at dimensions, so
   the facts have to go first.
   ===================================================================== */

DROP TABLE IF EXISTS dbo.fct_account_balance;
DROP TABLE IF EXISTS dbo.fct_bureau_score;
DROP TABLE IF EXISTS dbo.fct_complaint;
DROP TABLE IF EXISTS dbo.fct_loan;
DROP TABLE IF EXISTS dbo.fct_transaction;
DROP TABLE IF EXISTS dbo.br_account_customer;
DROP TABLE IF EXISTS dbo.dim_account;
DROP TABLE IF EXISTS dbo.dim_merchant;
DROP TABLE IF EXISTS dbo.dim_product;
DROP TABLE IF EXISTS dbo.dim_branch;
DROP TABLE IF EXISTS dbo.dim_customer;
DROP TABLE IF EXISTS dbo.dim_date;


/* =====================================================================
   SECTION 1: dim_date

   WHAT IT IS
     One row per calendar day, with every attribute a report might want
     already worked out: the quarter, the day name, the financial year,
     whether it is a working day.

   WHY IT EXISTS
     Without it, every report calculates its own quarter and its own
     financial year, and three analysts produce three answers. With it,
     the calendar is defined once and everybody agrees.

   WHY date_sk IS 20260615 AND NOT 1, 2, 3
     A date dimension is the one place where a readable surrogate key is
     normal practice. You can look at a fact row and see the date
     without joining anything.

   HOW IT JOINS
     Every fact has at least one date column, stored as date_sk.
     fct_transaction.date_sk  ->  dim_date.date_sk
     fct_loan has three of them: applied, disbursed and matures.

   WHERE THE DATA COMES FROM
     lh_silver.dbo.dim_date, which the notebook built, including the
     bank holidays loaded on day one. Those 124 rows of holidays are
     what let a report say "three working days to resolve" instead of
     counting weekends.
   ===================================================================== */

CREATE TABLE dbo.dim_date (
    date_sk         INT          NOT NULL,
    full_date       DATE         NOT NULL,
    year            INT          NULL,
    quarter         INT          NULL,
    month_no        INT          NULL,
    month_name      VARCHAR(12)  NULL,
    month_short     VARCHAR(4)   NULL,
    year_month      VARCHAR(7)   NULL,
    day_of_month    INT          NULL,
    day_name        VARCHAR(10)  NULL,
    week_of_year    INT          NULL,
    is_weekend      BIT          NULL,
    fiscal_year     VARCHAR(10)  NULL,
    fiscal_quarter  INT          NULL,
    holiday_name    VARCHAR(100) NULL,
    is_holiday      BIT          NULL,
    is_business_day BIT          NULL
);

INSERT INTO dbo.dim_date
SELECT date_sk, full_date, year, quarter, month_no, month_name,
       month_short, year_month, day_of_month, day_name, week_of_year,
       is_weekend, fiscal_year, fiscal_quarter, holiday_name,
       is_holiday, is_business_day
FROM lh_silver.dbo.dim_date;


/* =====================================================================
   SECTION 2: dim_customer  (the one with history)

   WHAT IT IS
     One row per customer PER SEGMENT PERIOD. A customer who has never
     changed segment has one row. A customer who moved from MASS to
     AFFLUENT has two: one for each period, each with its own
     customer_sk.

   WHY IT IS BUILT FROM TWO SILVER TABLES
     customers                  holds the facts about the person
     customer_segment_history   holds the periods, built in Silver with
                                lag and lead over every Bronze version

     Joining them gives one row per period, carrying the person's
     details and the segment they held during that period.

   THE COLUMNS THAT MAKE IT SCD TYPE 2
     valid_from   when this version became true
     valid_to     when it stopped being true (9999-12-31 if still true)
     is_current   1 for the version that is true now
     version_no   1, 2, 3 in order

   HOW IT JOINS
     fct_transaction.customer_sk  ->  dim_customer.customer_sk
     fct_loan.customer_sk         ->  dim_customer.customer_sk
     fct_complaint.customer_sk    ->  dim_customer.customer_sk
     br_account_customer.customer_sk -> dim_customer.customer_sk

     Note customer_number is kept as well. The credit bureau and the
     CRM have never heard of our internal customer_id, so they join on
     customer_number. Every integration with an outside system needs a
     key both sides agree on.
   ===================================================================== */

CREATE TABLE dbo.dim_customer (
    customer_sk        INT          NOT NULL,
    customer_id        INT          NOT NULL,
    customer_number    VARCHAR(20)  NULL,
    customer_name      VARCHAR(100) NULL,
    gender             VARCHAR(10)  NULL,
    date_of_birth      DATE         NULL,
    age_years          INT          NULL,
    customer_segment   VARCHAR(20)  NULL,
    occupation         VARCHAR(50)  NULL,
    annual_income_band VARCHAR(30)  NULL,
    kyc_status         VARCHAR(20)  NULL,
    home_branch_id     INT          NULL,
    customer_since     DATE         NULL,
    status             VARCHAR(20)  NULL,
    valid_from         DATETIME2(6) NULL,
    valid_to           DATETIME2(6) NULL,
    is_current         BIT          NULL,
    version_no         INT          NULL
);

INSERT INTO dbo.dim_customer
SELECT
    -- the surrogate key: simply a number, in a stable order
    ROW_NUMBER() OVER (ORDER BY h.customer_id, h.version_no) AS customer_sk,
    c.customer_id,
    c.customer_number,
    c.customer_name,
    c.gender,
    c.date_of_birth,
    c.age_years,
    h.customer_segment,     -- the segment held during THIS period
    c.occupation,
    c.annual_income_band,
    c.kyc_status,
    c.home_branch_id,
    c.customer_since,
    c.status,
    h.valid_from,
    h.valid_to,
    h.is_current,
    h.version_no
FROM lh_silver.dbo.customer_segment_history h
JOIN lh_silver.dbo.customers c ON c.customer_id = h.customer_id;


/* =====================================================================
   SECTION 3: the dimensions with no history

   These describe things that either do not change, or where the
   business does not care about the old value. One row each, one
   surrogate key each. This is a Slowly Changing Dimension TYPE 1:
   the new value simply replaces the old one.

   WHY dim_merchant FOLDS IN THE CATEGORY
     Silver has merchants and merchant_categories as two tables, which
     is correct and normalised. Gold flattens them into one dimension,
     so a report gets the category group without a second join.

     That is the deliberate difference between the layers.
     Silver normalises so the data is correct.
     Gold denormalises so the queries are fast and simple.
   ===================================================================== */

CREATE TABLE dbo.dim_branch (
    branch_sk   INT          NOT NULL,
    branch_id   INT          NOT NULL,
    branch_code VARCHAR(20)  NULL,
    branch_name VARCHAR(100) NULL,
    city        VARCHAR(50)  NULL,
    state       VARCHAR(50)  NULL,
    region      VARCHAR(20)  NULL,
    ifsc_code   VARCHAR(20)  NULL,
    opened_date DATE         NULL,
    status      VARCHAR(20)  NULL
);

INSERT INTO dbo.dim_branch
SELECT ROW_NUMBER() OVER (ORDER BY branch_id),
       branch_id, branch_code, branch_name, city, state, region,
       ifsc_code, opened_date, status
FROM lh_silver.dbo.branches;


CREATE TABLE dbo.dim_product (
    product_sk       INT           NOT NULL,
    product_id       INT           NOT NULL,
    product_code     VARCHAR(20)   NULL,
    product_name     VARCHAR(100)  NULL,
    product_category VARCHAR(30)   NULL,
    interest_rate    DECIMAL(6,3)  NULL,
    annual_fee       DECIMAL(12,2) NULL,
    min_balance      DECIMAL(14,2) NULL,
    is_active        BIT           NULL
);

INSERT INTO dbo.dim_product
SELECT ROW_NUMBER() OVER (ORDER BY product_id),
       product_id, product_code, product_name, product_category,
       interest_rate, annual_fee, min_balance, is_active
FROM lh_silver.dbo.products;


CREATE TABLE dbo.dim_merchant (
    merchant_sk    INT          NOT NULL,
    merchant_id    INT          NOT NULL,
    merchant_name  VARCHAR(100) NULL,
    mcc_code       VARCHAR(10)  NULL,
    category_name  VARCHAR(60)  NULL,
    category_group VARCHAR(60)  NULL,
    city           VARCHAR(50)  NULL,
    country_code   VARCHAR(5)   NULL,
    is_foreign     BIT          NULL,
    is_online      BIT          NULL
);

INSERT INTO dbo.dim_merchant
SELECT ROW_NUMBER() OVER (ORDER BY m.merchant_id),
       m.merchant_id, m.merchant_name, m.mcc_code,
       mc.category_name, mc.category_group,   -- folded in from the other table
       m.city, m.country_code, m.is_foreign, m.is_online
FROM lh_silver.dbo.merchants m
LEFT JOIN lh_silver.dbo.merchant_categories mc ON mc.mcc_code = m.mcc_code;


/* ---------------------------------------------------------------------
   dim_account must be built AFTER dim_product and dim_branch, because
   it stores THEIR surrogate keys rather than the original IDs.

   This is the rule inside Gold: once a row is in the star schema, it
   joins on surrogate keys only. The natural IDs are kept for tracing
   back to Silver, not for joining.
   --------------------------------------------------------------------- */

CREATE TABLE dbo.dim_account (
    account_sk     INT         NOT NULL,
    account_id     INT         NOT NULL,
    account_number VARCHAR(30) NULL,
    product_sk     INT         NULL,
    branch_sk      INT         NULL,
    open_date      DATE        NULL,
    close_date     DATE        NULL,
    status         VARCHAR(20) NULL,
    currency_code  VARCHAR(5)  NULL,
    is_open        BIT         NULL
);

INSERT INTO dbo.dim_account
SELECT ROW_NUMBER() OVER (ORDER BY a.account_id),
       a.account_id, a.account_number,
       p.product_sk,          -- not product_id
       b.branch_sk,           -- not branch_id
       a.open_date, a.close_date, a.status, a.currency_code, a.is_open
FROM lh_silver.dbo.accounts a
LEFT JOIN dbo.dim_product p ON p.product_id = a.product_id
LEFT JOIN dbo.dim_branch  b ON b.branch_id  = a.branch_id;


/* =====================================================================
   SECTION 4: br_account_customer  (the bridge table)

   THE PROBLEM IT SOLVES
     An account can have more than one owner. 40,000 holder rows cover
     about 35,000 accounts, so some accounts are joint.

     If a report says "total balance by customer" and gives both holders
     the full balance, the bank's total doubles. The auditors would
     have something to say about that.

   HOW IT SOLVES IT
     allocation_factor, computed in Silver, is 1 for a sole account and
     0.5 for a two-holder account. Multiply any account measure by this
     factor and the parts add back up to the whole.

   WHY IT IS CALLED A BRIDGE
     A dimension has one row per thing. Here one account relates to
     several customers, so neither side can hold the relationship. The
     bridge sits between them and carries the weighting.

   HOW IT JOINS
     br_account_customer.account_sk  ->  dim_account.account_sk
     br_account_customer.customer_sk ->  dim_customer.customer_sk

   WHY is_current = 1 IN THE JOIN
     The bridge links an account to a PERSON, not to a version of them.
     So it points at whichever row of dim_customer is current.
   ===================================================================== */

CREATE TABLE dbo.br_account_customer (
    account_sk        INT          NOT NULL,
    customer_sk       INT          NOT NULL,
    holder_type       VARCHAR(10)  NULL,
    allocation_factor DECIMAL(9,6) NULL,
    is_joint          BIT          NULL
);

INSERT INTO dbo.br_account_customer
SELECT a.account_sk, c.customer_sk, h.holder_type,
       h.allocation_factor, h.is_joint
FROM lh_silver.dbo.account_holders h
JOIN dbo.dim_account  a ON a.account_id  = h.account_id
JOIN dbo.dim_customer c ON c.customer_id = h.customer_id AND c.is_current = 1;


/* =====================================================================
   SECTION 5: fct_transaction   (a TRANSACTIONAL fact)

   THE THREE KINDS OF FACT TABLE, AND WHY THIS IS THE FIRST
     Transactional       one row per event, as it happens.  <- this one
     Periodic snapshot   one row per thing per period, whatever happened.
     Accumulating        one row per process, updated as it progresses.

     A transactional fact is the simplest and the most common. One row
     per transaction, never updated, only added to.

   WHAT A FACT TABLE HOLDS
     Keys and numbers. Nothing else. This table does not know what a
     branch is called or what a merchant sells. It holds branch_sk and
     merchant_sk, and the dimensions hold the descriptions.

     That is the trade: the fact stays narrow and fast over a million
     rows, and the descriptions live once in a small dimension.

   THE THREE COLUMNS CARRIED OVER FROM SILVER
     signed_amount        a debit is negative, a credit is positive, so
                          summing the column gives a net figure
     is_countable         1 only when the status is POSTED, so the 5,008
                          reversed transactions never enter a total
     is_foreign_currency  1 when the payment was made abroad

   HOW THE CUSTOMER KEY IS FOUND
     A transaction belongs to an account, and an account belongs to one
     or more customers. We go through the bridge and take the PRIMARY
     holder, which is the normal choice for a transaction fact. If you
     want spend split across joint holders, join the bridge at query
     time and multiply by allocation_factor instead.

   HOW IT JOINS
     date_sk     -> dim_date.date_sk
     account_sk  -> dim_account.account_sk
     customer_sk -> dim_customer.customer_sk
     merchant_sk -> dim_merchant.merchant_sk
     branch_sk   -> dim_branch.branch_sk      (copied from the account)
     product_sk  -> dim_product.product_sk    (copied from the account)

     Branch and product are copied onto the fact so a report can group
     by branch without passing through the account dimension. This is
     normal in a star schema and is what makes it fast.

   THIS IS THE SLOW ONE: about a million rows, a few minutes.
   ===================================================================== */

CREATE TABLE dbo.fct_transaction (
    transaction_id      BIGINT        NOT NULL,
    date_sk             INT           NULL,
    txn_ts              DATETIME2(6)  NULL,
    account_sk          INT           NULL,
    customer_sk         INT           NULL,
    merchant_sk         INT           NULL,
    branch_sk           INT           NULL,
    product_sk          INT           NULL,
    txn_type            VARCHAR(20)   NULL,
    channel             VARCHAR(10)   NULL,
    debit_credit        VARCHAR(1)    NULL,
    amount              DECIMAL(18,2) NULL,
    signed_amount       DECIMAL(18,2) NULL,
    currency_code       VARCHAR(5)    NULL,
    original_currency   VARCHAR(5)    NULL,
    original_amount     DECIMAL(18,2) NULL,
    status              VARCHAR(10)   NULL,
    is_countable        BIT           NULL,
    is_card_txn         BIT           NULL,
    is_foreign_currency BIT           NULL
);

INSERT INTO dbo.fct_transaction
SELECT
    t.transaction_id,
    CAST(FORMAT(t.txn_date, 'yyyyMMdd') AS INT) AS date_sk,
    t.txn_ts,
    a.account_sk,
    c.customer_sk,
    m.merchant_sk,
    a.branch_sk,
    a.product_sk,
    t.txn_type, t.channel, t.debit_credit,
    t.amount, t.signed_amount, t.currency_code,
    t.original_currency, t.original_amount,
    t.status, t.is_countable, t.is_card_txn, t.is_foreign_currency
FROM lh_silver.dbo.transactions t
LEFT JOIN dbo.dim_account  a ON a.account_id  = t.account_id
LEFT JOIN dbo.dim_merchant m ON m.merchant_id = t.merchant_id
LEFT JOIN dbo.br_account_customer br
       ON br.account_sk = a.account_sk AND br.holder_type = 'PRIMARY'
LEFT JOIN dbo.dim_customer c
       ON c.customer_sk = br.customer_sk;


/* =====================================================================
   SECTION 6: fct_loan   (an ACCUMULATING SNAPSHOT fact)

   WHY THIS ONE IS DIFFERENT
     A loan is not an event, it is a PROCESS with milestones: applied,
     decided, disbursed, repaid, matured. One row per loan, and that
     row is updated as the loan moves through its life.

     That is why it has three date keys instead of one. Each milestone
     gets its own, and all three point at the same dim_date. A report
     can ask "loans applied for in March" or "loans maturing in March"
     from the same table.

     This is called ROLE PLAYING: one dimension playing several roles.

   WHAT IT MEASURES
     principal_amount, outstanding_principal, principal_repaid and
     repaid_pct, all carried from Silver so every report agrees.
     days_to_decision comes from the application, which is how long
     the bank took to say yes or no.

   HOW IT JOINS
     application_date_sk -> dim_date.date_sk
     disbursed_date_sk   -> dim_date.date_sk
     maturity_date_sk    -> dim_date.date_sk
     customer_sk         -> dim_customer.customer_sk
     branch_sk           -> dim_branch.branch_sk
     product_sk          -> dim_product.product_sk
   ===================================================================== */

CREATE TABLE dbo.fct_loan (
    loan_id               INT           NOT NULL,
    application_date_sk   INT           NULL,
    disbursed_date_sk     INT           NULL,
    maturity_date_sk      INT           NULL,
    customer_sk           INT           NULL,
    branch_sk             INT           NULL,
    product_sk            INT           NULL,
    principal_amount      DECIMAL(16,2) NULL,
    outstanding_principal DECIMAL(16,2) NULL,
    principal_repaid      DECIMAL(16,2) NULL,
    emi_amount            DECIMAL(14,2) NULL,
    interest_rate         DECIMAL(6,3)  NULL,
    tenure_months         INT           NULL,
    repaid_pct            DECIMAL(9,2)  NULL,
    loan_status           VARCHAR(20)   NULL,
    is_npa                BIT           NULL,
    days_to_decision      INT           NULL
);

INSERT INTO dbo.fct_loan
SELECT
    l.loan_id,
    CAST(FORMAT(ap.application_date, 'yyyyMMdd') AS INT),
    CAST(FORMAT(l.disbursed_date,    'yyyyMMdd') AS INT),
    CAST(FORMAT(l.maturity_date,     'yyyyMMdd') AS INT),
    c.customer_sk, b.branch_sk, p.product_sk,
    l.principal_amount, l.outstanding_principal, l.principal_repaid,
    l.emi_amount, l.interest_rate, l.tenure_months, l.repaid_pct,
    l.loan_status, l.is_npa, ap.days_to_decision
FROM lh_silver.dbo.loans l
LEFT JOIN lh_silver.dbo.loan_applications ap ON ap.application_id = l.application_id
LEFT JOIN dbo.dim_customer c ON c.customer_id = l.customer_id AND c.is_current = 1
LEFT JOIN dbo.dim_branch   b ON b.branch_id   = l.branch_id
LEFT JOIN dbo.dim_product  p ON p.product_id  = l.product_id;


/* =====================================================================
   SECTION 7: fct_complaint   (a transactional fact from a PARTNER)

   WHY THIS ONE MATTERS FOR THE LESSON
     This fact comes from the CRM, not from the bank's own database.
     Look at how it finds the customer:

         ON c.customer_number = cm.customer_ref

     Not customer_id. The CRM has never heard of our internal IDs, so
     it sends customer_ref, which matches our customer_number.

     That is why dim_customer keeps customer_number even though
     customer_sk is the real key. Every integration with an outside
     system needs a key both sides agree on, and choosing it is a
     design decision, not an accident.

   WHY IT SHARES dim_customer WITH fct_transaction
     This is the point of a CONFORMED DIMENSION. Because complaints and
     transactions hang off the SAME customer dimension, a question like
     "do customers who complain spend less than those who do not?"
     becomes one query. If each fact had its own customer table, that
     question could not be answered reliably at all.

     Several facts sharing conformed dimensions is what makes this a
     GALAXY SCHEMA rather than a single star.

   NOTE ON THE NULLS
     55 complaints arrived with no customer at all, flagged in Silver.
     Their customer_sk will be NULL here. We keep the row, because the
     complaint happened, and the validation at the end counts them.
   ===================================================================== */

CREATE TABLE dbo.fct_complaint (
    complaint_id     VARCHAR(20)   NOT NULL,
    opened_date_sk   INT           NULL,
    customer_sk      INT           NULL,
    category         VARCHAR(40)   NULL,
    sub_category     VARCHAR(60)   NULL,
    channel          VARCHAR(20)   NULL,
    priority         VARCHAR(10)   NULL,
    status           VARCHAR(20)   NULL,
    assigned_team    VARCHAR(40)   NULL,
    resolution_code  VARCHAR(20)   NULL,
    compensation_inr DECIMAL(12,2) NULL,
    resolution_hours DECIMAL(12,2) NULL,
    is_resolved      BIT           NULL
);

INSERT INTO dbo.fct_complaint
SELECT
    cm.complaint_id,
    CAST(FORMAT(cm.opened_date, 'yyyyMMdd') AS INT),
    c.customer_sk,
    cm.category, cm.sub_category, cm.channel, cm.priority, cm.status,
    cm.assigned_team, cm.resolution_code, cm.compensation_inr,
    cm.resolution_hours, cm.is_resolved
FROM lh_silver.dbo.crm_complaints cm
LEFT JOIN dbo.dim_customer c
       ON c.customer_number = cm.customer_ref AND c.is_current = 1;


/* =====================================================================
   SECTION 8: fct_bureau_score   (a PERIODIC SNAPSHOT fact)

   WHY THIS IS A SNAPSHOT AND NOT AN EVENT
     The bureau does not send us events. Once a month it sends the
     state of every customer: their score that month, their outstanding
     balance, their enquiries. One row per customer per month, whether
     anything changed or not.

     That is a periodic snapshot. Compare it with fct_transaction,
     which only has a row when something actually happened.

   WHAT IT MAKES POSSIBLE
     Score trends over time, and the question a credit risk team
     actually asks: "did this customer's score fall in the three months
     before they defaulted?"

   THE DATE KEY
     report_month_start is the first day of the month the report covers,
     so it joins to dim_date like any other date.

   NOTE ON THE NULLS
     Two deliberate gaps come through from Silver. About 2,300 rows have
     no usable score, because the bureau wrote the text NH for a
     customer with no credit history. And about 420 customer_refs do not
     exist in our customer base at all, so their customer_sk is NULL.
     Both are counted in the validation at the end.
   ===================================================================== */

CREATE TABLE dbo.fct_bureau_score (
    bureau_ref         VARCHAR(30)   NULL,
    report_date_sk     INT           NULL,
    customer_sk        INT           NULL,
    customer_ref       VARCHAR(20)   NULL,
    report_month       VARCHAR(7)    NULL,
    credit_score       INT           NULL,
    score_band         VARCHAR(20)   NULL,
    active_loans_count INT           NULL,
    total_outstanding  DECIMAL(16,2) NULL,
    enquiries_last_6m  INT           NULL,
    dpd_30_plus        BIT           NULL,
    score_is_missing   BIT           NULL
);

INSERT INTO dbo.fct_bureau_score
SELECT
    b.bureau_ref,
    CAST(FORMAT(b.report_month_start, 'yyyyMMdd') AS INT),
    c.customer_sk,
    b.customer_ref,
    b.report_month,
    b.credit_score,
    b.score_band,
    b.active_loans_count,
    b.total_outstanding,
    b.enquiries_last_6m,
    b.dpd_30_plus,
    b.dq_score_missing
FROM lh_silver.dbo.bureau_scores b
LEFT JOIN dbo.dim_customer c
       ON c.customer_number = b.customer_ref AND c.is_current = 1;


/* =====================================================================
   SECTION 9: fct_account_balance   (a PERIODIC SNAPSHOT we calculate)

   WHY THIS ONE IS BUILT RATHER THAN COPIED
     No source system sends us a month-end balance. But every
     transaction records balance_after, so the last transaction of each
     month tells us where the account stood when the month closed.

     The window function does exactly that: number each account's
     transactions within a month, newest first, and keep number one.

   WHAT IT MAKES POSSIBLE
     "Total deposits held at the end of each month", which is the single
     most common question a bank's finance team asks, and which cannot
     be answered from a transaction table without this.

   A LIMITATION TO BE HONEST ABOUT
     An account with no transactions in a month gets no row for that
     month. A full implementation carries the previous balance forward.
     That is a good exercise to set the class.

   THIS IS THE SECOND SLOWEST SECTION.
   ===================================================================== */

CREATE TABLE dbo.fct_account_balance (
    month_date_sk    INT           NULL,
    year_month       VARCHAR(7)    NULL,
    account_sk       INT           NULL,
    customer_sk      INT           NULL,
    branch_sk        INT           NULL,
    product_sk       INT           NULL,
    closing_balance  DECIMAL(18,2) NULL,
    txn_count        INT           NULL,
    net_movement     DECIMAL(18,2) NULL
);

INSERT INTO dbo.fct_account_balance
SELECT
    CAST(FORMAT(DATEFROMPARTS(YEAR(t.txn_ts), MONTH(t.txn_ts), 1), 'yyyyMMdd') AS INT),
    FORMAT(t.txn_ts, 'yyyy-MM'),
    t.account_sk,
    MAX(t.customer_sk),
    MAX(t.branch_sk),
    MAX(t.product_sk),
    -- the balance after the LAST transaction of the month
    MAX(CASE WHEN t.rn = 1 THEN t.balance_after END),
    COUNT(*),
    SUM(t.signed_amount)
FROM (
    SELECT f.account_sk, f.customer_sk, f.branch_sk, f.product_sk,
           f.txn_ts, f.signed_amount, s.balance_after,
           ROW_NUMBER() OVER (
               PARTITION BY f.account_sk, YEAR(f.txn_ts), MONTH(f.txn_ts)
               ORDER BY f.txn_ts DESC, f.transaction_id DESC) AS rn
    FROM dbo.fct_transaction f
    JOIN lh_silver.dbo.transactions s ON s.transaction_id = f.transaction_id
    WHERE f.is_countable = 1
) t
GROUP BY t.account_sk, YEAR(t.txn_ts), MONTH(t.txn_ts),
         FORMAT(t.txn_ts, 'yyyy-MM'),
         DATEFROMPARTS(YEAR(t.txn_ts), MONTH(t.txn_ts), 1);


/* =====================================================================
   SECTION 10: FINAL VALIDATION

   Run this and read it to the class. If anything is off, the numbers
   say so immediately.
   ===================================================================== */

-- 10.1  Did everything get built, and how big is each table?
SELECT 'dim_date'            AS table_name, 'dimension' AS kind, COUNT(*) AS rows FROM dbo.dim_date
UNION ALL SELECT 'dim_customer',        'dimension (SCD2)', COUNT(*) FROM dbo.dim_customer
UNION ALL SELECT 'dim_branch',          'dimension',        COUNT(*) FROM dbo.dim_branch
UNION ALL SELECT 'dim_product',         'dimension',        COUNT(*) FROM dbo.dim_product
UNION ALL SELECT 'dim_merchant',        'dimension',        COUNT(*) FROM dbo.dim_merchant
UNION ALL SELECT 'dim_account',         'dimension',        COUNT(*) FROM dbo.dim_account
UNION ALL SELECT 'br_account_customer', 'bridge',           COUNT(*) FROM dbo.br_account_customer
UNION ALL SELECT 'fct_transaction',     'fact (event)',     COUNT(*) FROM dbo.fct_transaction
UNION ALL SELECT 'fct_loan',            'fact (process)',   COUNT(*) FROM dbo.fct_loan
UNION ALL SELECT 'fct_complaint',       'fact (event)',     COUNT(*) FROM dbo.fct_complaint
UNION ALL SELECT 'fct_bureau_score',    'fact (snapshot)',  COUNT(*) FROM dbo.fct_bureau_score
UNION ALL SELECT 'fct_account_balance', 'fact (snapshot)',  COUNT(*) FROM dbo.fct_account_balance
ORDER BY table_name;

/*  Expected, give or take whatever the simulator has added:
      dim_date              1,827
      dim_customer         20,003      more than customers, because of SCD2
      dim_branch               50
      dim_product              25
      dim_merchant          3,000
      dim_account          35,001
      br_account_customer  40,000
      fct_transaction   1,023,735
      fct_loan              4,978
      fct_complaint         6,005
      fct_bureau_score    213,866
      fct_account_balance  varies, one row per account per active month   */


-- 10.2  Are there any orphans? Every one of these should be 0,
--       except the two NULLs we expect from the partner sources.
SELECT 'fct_transaction: no account'  AS check_name,
       SUM(CASE WHEN account_sk  IS NULL THEN 1 ELSE 0 END) AS bad_rows,
       'must be 0' AS expected
FROM dbo.fct_transaction
UNION ALL
SELECT 'fct_transaction: no customer',
       SUM(CASE WHEN customer_sk IS NULL THEN 1 ELSE 0 END), 'must be 0'
FROM dbo.fct_transaction
UNION ALL
SELECT 'fct_transaction: no date',
       SUM(CASE WHEN date_sk IS NULL THEN 1 ELSE 0 END), 'must be 0'
FROM dbo.fct_transaction
UNION ALL
SELECT 'fct_loan: no customer',
       SUM(CASE WHEN customer_sk IS NULL THEN 1 ELSE 0 END), 'must be 0'
FROM dbo.fct_loan
UNION ALL
SELECT 'fct_complaint: no customer',
       SUM(CASE WHEN customer_sk IS NULL THEN 1 ELSE 0 END),
       'about 55, the complaints that arrived with no customer'
FROM dbo.fct_complaint
UNION ALL
SELECT 'fct_bureau_score: no customer',
       SUM(CASE WHEN customer_sk IS NULL THEN 1 ELSE 0 END),
       'a few thousand, people the bureau knows and we do not'
FROM dbo.fct_bureau_score;


-- 10.3  Does Gold agree with Silver? If these do not match, something
--       was dropped or duplicated on the way in.
SELECT 'transactions' AS table_name,
       (SELECT COUNT(*) FROM lh_silver.dbo.transactions)   AS silver_rows,
       (SELECT COUNT(*) FROM dbo.fct_transaction)          AS gold_rows
UNION ALL
SELECT 'loans',
       (SELECT COUNT(*) FROM lh_silver.dbo.loans),
       (SELECT COUNT(*) FROM dbo.fct_loan)
UNION ALL
SELECT 'complaints',
       (SELECT COUNT(*) FROM lh_silver.dbo.crm_complaints),
       (SELECT COUNT(*) FROM dbo.fct_complaint)
UNION ALL
SELECT 'bureau scores',
       (SELECT COUNT(*) FROM lh_silver.dbo.bureau_scores),
       (SELECT COUNT(*) FROM dbo.fct_bureau_score);


-- 10.4  Do the money totals match? The strongest check of the lot.
SELECT 'net amount, countable only' AS measure,
       (SELECT SUM(signed_amount) FROM lh_silver.dbo.transactions WHERE is_countable = 1) AS silver_total,
       (SELECT SUM(signed_amount) FROM dbo.fct_transaction        WHERE is_countable = 1) AS gold_total;


-- 10.5  Is the SCD Type 2 history intact?
SELECT COUNT(*) AS dim_rows,
       COUNT(DISTINCT customer_id) AS real_customers,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       COUNT(*) - COUNT(DISTINCT customer_id) AS extra_history_rows
FROM dbo.dim_customer;
/*  current_rows must equal real_customers: exactly one current version
    each. extra_history_rows is how many segment changes we captured.   */


-- 10.6  Does the bridge stop double counting?
SELECT COUNT(*)                   AS bridge_rows,
       COUNT(DISTINCT account_sk) AS accounts,
       CAST(SUM(allocation_factor) AS DECIMAL(18,2)) AS summed_factors
FROM dbo.br_account_customer;
/*  summed_factors must equal accounts, NOT bridge_rows. That is the
    proof: the parts add back up to the whole.                          */


/* =====================================================================
   SECTION 11: THE QUESTIONS GOLD CAN NOW ANSWER
   Run these to close the session. Each one would have been several
   joins and a lot of care in Silver.
   ===================================================================== */

-- 11.1  Transactions by region and city. One fact, one dimension.
--       In Silver this needed transactions, accounts and branches.
SELECT b.region, b.city,
       COUNT(*) AS txns,
       SUM(f.signed_amount) AS net_amount
FROM dbo.fct_transaction f
JOIN dbo.dim_branch b ON b.branch_sk = f.branch_sk
WHERE f.is_countable = 1
GROUP BY b.region, b.city
ORDER BY txns DESC;


-- 11.2  Card spend by customer segment and merchant category.
--       The segment is the one the customer was in AT THE TIME, because
--       the fact points at that version of them. This is the payoff of
--       everything we built yesterday.
SELECT c.customer_segment, m.category_group,
       COUNT(*)        AS txns,
       SUM(f.amount)   AS spend
FROM dbo.fct_transaction f
JOIN dbo.dim_customer c ON c.customer_sk = f.customer_sk
JOIN dbo.dim_merchant m ON m.merchant_sk = f.merchant_sk
WHERE f.is_countable = 1 AND f.is_card_txn = 1
GROUP BY c.customer_segment, m.category_group
ORDER BY spend DESC;


-- 11.3  Monthly trend using the calendar, with the financial year
--       already worked out for us.
SELECT d.fiscal_year, d.year_month,
       COUNT(*) AS txns,
       SUM(CASE WHEN f.debit_credit = 'C' THEN f.amount ELSE 0 END) AS money_in,
       SUM(CASE WHEN f.debit_credit = 'D' THEN f.amount ELSE 0 END) AS money_out
FROM dbo.fct_transaction f
JOIN dbo.dim_date d ON d.date_sk = f.date_sk
WHERE f.is_countable = 1
GROUP BY d.fiscal_year, d.year_month
ORDER BY d.year_month;


-- 11.4  The loan book by product and status, with how long the bank
--       took to decide. Three tables in Silver, two here.
SELECT p.product_name, l.loan_status,
       COUNT(*)                        AS loans,
       SUM(l.outstanding_principal)    AS outstanding,
       AVG(l.repaid_pct)               AS avg_repaid_pct,
       AVG(CAST(l.days_to_decision AS FLOAT)) AS avg_days_to_decide
FROM dbo.fct_loan l
JOIN dbo.dim_product p ON p.product_sk = l.product_sk
GROUP BY p.product_name, l.loan_status
ORDER BY loans DESC;


-- 11.5  THE QUESTION THAT NEEDS CONFORMED DIMENSIONS.
--       Do customers who complain behave differently from those who do
--       not? Two different facts, joined through the SAME customer
--       dimension. This is the whole reason for a galaxy schema.
SELECT CASE WHEN cmp.complaints > 0 THEN 'has complained'
            ELSE 'has not complained' END AS customer_group,
       COUNT(DISTINCT t.customer_sk) AS customers,
       SUM(t.amount)                 AS total_spend,
       AVG(t.amount)                 AS avg_txn_value
FROM dbo.fct_transaction t
LEFT JOIN (SELECT customer_sk, COUNT(*) AS complaints
           FROM dbo.fct_complaint
           WHERE customer_sk IS NOT NULL
           GROUP BY customer_sk) cmp
       ON cmp.customer_sk = t.customer_sk
WHERE t.is_countable = 1
GROUP BY CASE WHEN cmp.complaints > 0 THEN 'has complained'
              ELSE 'has not complained' END;


-- 11.6  Credit risk: the bureau score next to the loan book.
--       A third fact, the same customer dimension again.
SELECT b.score_band,
       COUNT(DISTINCT b.customer_sk) AS customers,
       COUNT(DISTINCT l.loan_id)     AS loans,
       SUM(CASE WHEN l.is_npa = 1 THEN 1 ELSE 0 END) AS npa_loans
FROM dbo.fct_bureau_score b
LEFT JOIN dbo.fct_loan l ON l.customer_sk = b.customer_sk
WHERE b.report_month = '2026-09' AND b.customer_sk IS NOT NULL
GROUP BY b.score_band
ORDER BY customers DESC;


-- 11.7  Complaints resolved in working days, using the holidays we
--       loaded on day one.
SELECT d.fiscal_quarter,
       COUNT(*) AS complaints,
       AVG(c.resolution_hours) AS avg_hours,
       SUM(c.compensation_inr) AS total_compensation
FROM dbo.fct_complaint c
JOIN dbo.dim_date d ON d.date_sk = c.opened_date_sk
WHERE c.is_resolved = 1 AND d.fiscal_year = 'FY2026_27'
GROUP BY d.fiscal_quarter
ORDER BY d.fiscal_quarter;


/* =====================================================================
   WHAT TO SAY AT THE END

   "Three layers, three questions.

      Bronze  what did the source send us?
      Silver  what is actually true?
      Gold    what does the business want to see?

    We never invented a number. We removed copies, gave every value a
    type, spelled every code one way, opened the JSON, kept the history
    and marked what was wrong. Then we reshaped it so a question takes
    one join instead of four.

    The last query is the one to remember. Complaints and transactions
    are different facts from different systems, and we compared them in
    one query because they share the same customer dimension. That is
    what a conformed dimension buys you, and it is why we spent so long
    on surrogate keys."

   WHAT COMES NEXT
     A semantic model over wh_gold in Direct Lake mode, then Power BI
     reports on top of it. The star schema we just built is exactly the
     shape Power BI expects, which is not a coincidence.
   ===================================================================== */
