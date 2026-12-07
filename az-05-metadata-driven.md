---
title: Metadata-driven ingestion with Data Factory
tag: Project
date: 2026-12-07
summary: Connect Data Factory to a local database and load many tables with one control-table pipeline.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson 4 done: `insurance_oltp` runs locally with data in it
- An Azure Data Factory in `rg-insurance-dev` (create it in the portal: Create a resource, Data Factory, Version V2)
- A Key Vault `insurance-kv-dev` holding the database password
- Lesson 2 done: a storage account with containers `bronze` and `settlements`

## Connect the cloud to your laptop

### Azure Data Factory Implementation

### Connecting to a Local (On-Premises) Source

Since PostgreSQL runs on a local laptop rather than in the cloud, ADF cannot reach it directly. A Self-Hosted Integration Runtime (SHIR) is installed locally, acting as a secure bridge between the laptop and Data Factory.

- Created a Self-Hosted Integration Runtime in ADF (Manage -> Integration runtimes)
- Downloaded and installed the SHIR software locally, registered using an authentication key
- Confirmed connection status: 'Self-hosted node is connected to the cloud service'

### Linked Services Built

| Linked Service | Connects To | Authentication |
|---|---|---|
| LS_KeyVault | insurance-kv-dev (Key Vault) | System-assigned managed identity |
| LS_InsuranceStorage | ADLS Gen2 / Blob storage account | Account key, pulled from Key Vault |
| LS_LocalPostgres | Local PostgreSQL (insurance_oltp) | Username + password, password pulled from Key Vault, via Self-hosted IR |

### Basic Copy Pipeline (Single Table)

An initial pipeline copied one table (customers) from PostgreSQL into the Bronze layer in ADLS Gen2, using a Copy Data activity with a Postgres source and an ADLS Gen2 sink.

**Issue encountered:** writing to Parquet format failed with a 'Java Runtime Environment cannot be found' error, because Parquet/ORC parsing requires a JRE on the Self-hosted IR machine. Resolved by switching the sink format to CSV (DelimitedText), which requires no additional runtime dependency.

## The control-table pattern

### Metadata-Driven Ingestion (Control Table Pattern)

Rather than building a separate pipeline per table, a single parameterized pipeline loops through a list of tables driven by a control table -- the standard enterprise pattern for ingesting many tables without duplicating pipeline logic.

### Control Table Design

| Column | Purpose |
|---|---|
| table_name | Which source table to pull |
| is_active | TRUE/FALSE toggle -- skip a table without deleting configuration |
| load_type | FULL vs INCREMENTAL |
| target_folder | Exact Bronze destination path |
| load_status | Checkpoint column -- PENDING / SUCCESS, used to safely resume failed runs |
| last_run_time | Timestamp of the last successful load |

### Pipeline Components

- Lookup activity (LKP_GetControlTable) -- queries the control table for active tables, 'First row only' unchecked so all rows return
- ForEach activity (FE_LoopTables) -- Items set to @activity('LKP_GetControlTable').output.value, runs Sequentially
- Copy Data activity nested inside the ForEach -- Source and Sink datasets parameterized with a tableName parameter, bound to @item().table_name on each loop iteration

### Making the Source/Sink Dynamic

- Dataset Parameters tab: added a String parameter tableName
- Connection tab: table field switched to 'Enter manually', set to the dynamic expression @dataset().tableName
- Sink file path built as: bronze / @{dataset().tableName} (container and 'bronze' segment kept static, only the table folder is dynamic)
- Inside the Copy activity: Source and Sink tableName parameter values both set to @item().table_name

### Extending to Multiple Source Systems (Postgres, SQL Server, API)

The same single control table scales to mixed source types by adding a few metadata columns, rather than creating a separate control table per source:

| New Column | Purpose |
|---|---|
| source_type | 'POSTGRES', 'SQLSERVER', 'API' -- identifies which connector to use |
| linked_service_name | Which ADF Linked Service applies to this row |
| source_object | Table name, or an API endpoint path |

Inside the ForEach loop, an If Condition activity branches on @item().source_type, routing to the correct Copy activity configuration for that source type -- still one pipeline overall, but with internal branching per source system.

### Fully Dynamic Linked Service (Parameterized Connections)

For scenarios with multiple servers/databases of the same type (e.g. several Postgres instances), the Linked Service itself can be parameterized:

- Linked Service parameters added: hostName, portNumber, dbName
- Linked Service connection fields bound to @linkedService().hostName / portNumber / dbName
- Dataset parameters mirror these and pass values down to the Linked Service
- Control table extended with host_name, port_number, db_name columns, each row can now point at a different server

## Reliability

### Error Handling & Reliability Patterns

### Partial Pipeline Failure (Mid-Copy Crash)

Scenario: a Copy activity fails partway through (e.g. 500 of 1000 rows copied) due to a connection or system-level failure -- not bad data.

- Since the sink pattern used here OVERWRITES the same target path on every run, simply re-running the pipeline is safe -- the incomplete file is fully replaced with a clean, complete load
- ADF Monitor -> 'Rerun from failed activity' resumes a multi-step pipeline without repeating activities that already succeeded
- At larger scale, a date-partitioned folder structure (e.g. bronze/customers/load_date=YYYY-MM-DD/) combined with a Delete-then-Copy pattern keeps every retry isolated to that day's batch only

### Row-Level Data Quality Failures (Different Problem)

Scenario: within a batch, some individual rows are genuinely bad (e.g. a text value in a column typed as integer). In this case the rows that already loaded successfully are NOT corrupted -- they are valid and should not be reloaded or deleted.

**Fix at Bronze:** enable Fault Tolerance on the Copy activity -- 'Skip incompatible rows', optionally with 'Log skipped rows' to a separate error log path. Good rows load successfully; bad rows are skipped and logged rather than failing the entire activity.

**Fix at Silver (after source data is corrected):** use a MERGE / UPSERT write behavior against a database target, keyed on the table's primary key. Rows that already exist are matched and left alone; only the previously-failed, now-corrected rows are inserted. This is only possible against a real database sink -- flat files do not support row-level match/insert logic, which is a further reason Silver and Gold must be database tables rather than buckets.

### Checkpointing a ForEach Loop

ADF's ForEach activity is treated as a single unit -- a failure partway through does not let 'Rerun from failed activity' resume only the unfinished tables. The practical, real-world solution is a checkpoint built manually via the control table:

- Add load_status and last_run_time columns to the control table
- Lookup query filters to WHERE is_active = true AND load_status != 'SUCCESS'
- A Stored Procedure / Script activity after each successful Copy updates that table's load_status to SUCCESS
- A plain re-run of the pipeline then only reprocesses tables that have not yet succeeded

## Reference: control table and claim risk scripts

### 1. OLTP Schema and Sample Data (PostgreSQL)

Creates the five source tables (agents, customers, policies, claims, payments) and generates 100+ realistic sample rows in each. Run once, after creating a fresh database to hold it.

CREATE TABLE agents ( agent_id SERIAL PRIMARY KEY, agent_name VARCHAR(100), region VARCHAR(50), hire_date DATE ); INSERT INTO agents (agent_name, region, hire_date) SELECT (ARRAY['James Miller','Sarah Chen','Robert Davis','Emily Wilson','Michael Brown', 'Linda Garcia','David Martinez','Jennifer Lee','William Clark','Jessica Lewis', 'Daniel Walker','Ashley Hall','Christopher Young','Amanda King','Matthew Wright', 'Elizabeth Scott','Joshua Green','Megan Adams','Andrew Baker','Nicole Nelson'])[s], (ARRAY['Northeast','Southeast','Midwest','Southwest','West'])[1 + floor(random()*5)::int], CURRENT_DATE - (floor(random()*3650)::int || ' days')::interval FROM generate_series(1,20) AS s; CREATE TABLE customers ( customer_id SERIAL PRIMARY KEY, first_name VARCHAR(50), last_name VARCHAR(50), date_of_birth DATE, city VARCHAR(50), state VARCHAR(2), phone VARCHAR(20), email VARCHAR(100) ); -- (populated with 120 generated rows using random name/city arrays) CREATE TABLE policies ( policy_id SERIAL PRIMARY KEY, customer_id INT REFERENCES customers(customer_id), agent_id INT REFERENCES agents(agent_id), policy_type VARCHAR(20), premium_amount NUMERIC(10,2), start_date DATE, end_date DATE ); -- (populated with 150 generated rows) CREATE TABLE claims ( claim_id SERIAL PRIMARY KEY, policy_id INT REFERENCES policies(policy_id), claim_date DATE, claim_amount NUMERIC(10,2), claim_status VARCHAR(20), claim_type VARCHAR(50) ); -- (populated with 200 generated rows) CREATE TABLE payments ( payment_id SERIAL PRIMARY KEY, claim_id INT REFERENCES claims(claim_id), payment_date DATE, payment_amount NUMERIC(10,2), payment_method VARCHAR(30) ); -- (populated with 180 generated rows)

### 2. Metadata-Driven Pipeline Control Table

Drives the Bronze ingestion pipeline — one row per source table, read by a Lookup activity and looped over by a ForEach activity in Data Factory, instead of building a separate pipeline per table.

CREATE TABLE pipeline_control ( control_id SERIAL PRIMARY KEY, table_name VARCHAR(50) NOT NULL, is_active BOOLEAN DEFAULT TRUE, load_type VARCHAR(20) DEFAULT 'FULL', target_folder VARCHAR(100) ); INSERT INTO pipeline_control (table_name, is_active, load_type, target_folder) VALUES ('agents', TRUE, 'FULL', 'bronze/agents'), ('customers', TRUE, 'FULL', 'bronze/customers'), ('policies', TRUE, 'FULL', 'bronze/policies'), ('claims', TRUE, 'FULL', 'bronze/claims'), ('payments', TRUE, 'FULL', 'bronze/payments');

### 2.1 Lookup Query (used inside the ADF Lookup activity)

SELECT table_name, target_folder FROM pipeline_control WHERE is_active = true;

### 2.2 Checkpoint Extension (for resumable loads)

Optional columns added to track per-table load status, so a re-run only reprocesses tables that have not yet succeeded.

ALTER TABLE pipeline_control ADD COLUMN load_status VARCHAR(20) DEFAULT 'PENDING'; ALTER TABLE pipeline_control ADD COLUMN last_run_time TIMESTAMP; -- Lookup query updated to only pull tables not yet successful: SELECT table_name, target_folder FROM pipeline_control WHERE is_active = true AND load_status != 'SUCCESS'; -- Run after each successful table load (e.g. in a follow-up activity): UPDATE pipeline_control SET load_status = 'SUCCESS', last_run_time = NOW() WHERE table_name = '<table_name_here>';

### 2.3 Multi-Source Extension (Postgres, SQL Server, API)

Additional columns allowing the same control table to drive ingestion from more than one type of source system.

ALTER TABLE pipeline_control ADD COLUMN source_type VARCHAR(20); -- 'POSTGRES', 'SQLSERVER', 'API' ALTER TABLE pipeline_control ADD COLUMN linked_service_name VARCHAR(100); -- which ADF Linked Service to use ALTER TABLE pipeline_control ADD COLUMN source_object VARCHAR(200); -- table name OR API endpoint

### 3. Claim Risk Results Table

Stores the outcome of the claim-risk check performed by the Azure Function for each claim processed.

CREATE TABLE claim_risk_results ( result_id SERIAL PRIMARY KEY, claim_id INT REFERENCES claims(claim_id), claim_amount NUMERIC(10,2), risk_level VARCHAR(20), checked_at TIMESTAMP DEFAULT NOW() );

### 3.1 Lookup Query — Pull Claims to Check

Used in a Lookup activity to retrieve real claims for the ForEach loop to process.

SELECT claim_id, claim_amount FROM claims LIMIT 5;

### 3.2 Lookup Query — Write the Result Back

Since the Script activity does not support this connector, a Lookup activity running an INSERT...RETURNING statement is used instead, inside the ForEach loop, after the Azure Function call.

INSERT INTO claim_risk_results (claim_id, claim_amount, risk_level) VALUES (@{item().claim_id}, @{item().claim_amount}, '@{activity('AF_CheckClaimRisk').output.riskLevel}') RETURNING result_id;

### 4. Azure Function: Claim Risk Check

An HTTP-triggered Azure Function (Node.js) that receives a claim amount and returns a simple risk classification. Called from Data Factory via an Azure Function activity, once per claim, inside a ForEach loop.

module.exports = async function (context, req) { context.log('CheckClaimRisk function triggered.'); const claimAmount = (req.query.claimAmount || (req.body && req.body.claimAmount)); if (claimAmount === undefined || claimAmount === null) { context.res = { status: 400, body: { error: "Please provide a claimAmount in the query string or request body." } }; return; } const amount = parseFloat(claimAmount); const riskLevel = amount > 5000 ? "HIGH" : "NORMAL"; context.res = { status: 200, body: { claimAmount: amount, riskLevel: riskLevel } }; };

### 4.1 Request Body Sent by Data Factory

Constructed dynamically inside the Azure Function activity so each loop iteration sends that claim's real amount, not a fixed value.

{"claimAmount": @{item().claim_amount}}

![The insurance project in one picture](img/az-project.png)

## Check yourself

Try to answer each question before you open it.

??? Why a control table and not one pipeline per table?
One pipeline plus a control table means a new table is a new row, not a new pipeline. It removes copy-paste, keeps one place to fix bugs, and lets an operator switch tables on or off with is_active.
???

??? A ForEach copying 40 tables fails on table 25. How do you avoid reloading 1 to 24?
Add a load_status column to the control table, filter the lookup to tables not yet SUCCESS, and update the status after each successful copy. A plain rerun then only does the remaining tables.
???

??? What is a self-hosted integration runtime and why was it needed?
It is software on a machine that can reach the source. Data Factory in the cloud cannot reach a laptop or an on-premises database, so the runtime makes an outbound connection to Azure and acts as the bridge.
???
