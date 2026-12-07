---
title: How to present this project in an interview
tag: Project
date: 2026-12-07
summary: A two-minute pitch, 19 practice questions with model answers and four troubleshooting scenarios drawn from the project.
---

## Prerequisites

- You have built, or at least read, the project lessons: Bronze 1 to 3, Silver 1 and 2, Gold 1 to 4.
- You can open the architecture diagram in the [project overview](#/post/proj-00-overview) and point to each box.
- Say the answers out loud. Reading is not enough for an interview.

> Important: Use these as a guide to your own words. Interviewers can tell a memorised answer from a lived one, so replace the example details with what you saw when you ran the labs.

## Your two-minute project pitch

Practise this until it sounds natural, then adapt it.

1. **The problem.** "A retail bank had data in seven places: a core banking database, monthly credit bureau files, daily CRM complaint exports, Excel branch targets, a bank holiday list, an exchange rate API and a live card feed. Nobody could answer a simple question in one query."
2. **The design.** "I built a medallion lakehouse on Microsoft Fabric. Bronze keeps raw data, append only. Silver cleans and types it with PySpark notebooks. Gold is a star schema in a Warehouse, with a semantic model on top."
3. **The hard parts.** "Incremental loading with a control table and watermarks. De-duplication and slowly changing history in Silver. Reversed transactions kept in the data but excluded from every measure. A real-time path for card authorisations."
4. **The result.** "A report and a data agent that answer from one agreed definition of every number, and a fraud alert that fires within minutes."

## Questions to practise

Click a question, answer it aloud first, then open it to compare.

??? Why did you use a medallion architecture and not load straight into a warehouse?
Each layer answers one question. Bronze: what did the source send us? Silver: what is actually true? Gold: what does the business want to see? Keeping raw data means a mistake in cleaning can be fixed by re-running Silver, without going back to the source. It also gives you an audit trail.
???

??? How does your incremental load work?
A control table lists every source table, its primary key, whether it is a full or incremental load, and its watermark column. A second table stores the last watermark per table. The pipeline looks up the table list, loops over it, and for incremental tables copies only rows where the watermark column is greater than the last one stored. After a successful copy, a stored procedure moves the watermark forward and writes a row to a run log. The first run uses 1900-01-01, so it loads everything.
???

??? What happens when the pipeline runs and nothing has changed?
It copies zero rows for those tables and leaves the watermark where it is. I tested this on purpose: a run with no changes, then a run after adding one row in the source. The second run loaded exactly one row. Testing the empty and the one-row case proves the watermark logic works.
???

??? Why a read-only database login for the pipeline?
So a pipeline mistake cannot change bank data. The login can connect and select from the `core` schema and nothing else. It is the same principle as least privilege in production.
???

??? Why does Bronze have extra columns like the pipeline run ID and load time?
They are the audit trail. For any row you can say which run loaded it and when, or which file it came from. Without them you cannot trace a bad number back to its source load.
???

??? How did you load the monthly credit bureau files and make sure each file is loaded once?
I keep a file log table. The pipeline lists the files in the landing folder with Get metadata, compares them with the log, and a ForEach loop copies only the files that are not logged yet. After each file loads, the log is updated. A rerun therefore loads only new files.
???

??? Where did you use a shortcut and why?
For the bank holidays file, which lives in an Azure storage account. A shortcut shows the file inside the lakehouse without copying it. A small pipeline then lands it as a Bronze table. It is the lesson in pointing at data versus copying it.
???

??? How do you remove duplicates in Silver?
Two rules. For full-load tables such as branches, keep only the latest load (`latest_snapshot`), because every run copies the whole table. For incremental tables, keep the newest version of each key by `updated_at` (`latest_version`), using a window function with `row_number`, ordered newest first, keeping row 1. A second sort column breaks ties.
???

??? What data quality problems did you find and how did you handle them?
Credit scores with the text NH for no history, blank scores, mixed-case bands, two date formats in the same column, duplicate customer-month rows, complaint categories spelled five ways, duplicate complaint ids, resolved dates earlier than opened dates, and nulls in customer references. I never dropped bad rows silently. I cleaned what could be cleaned, set the rest to null and added a data quality flag, then counted the flags in a summary notebook.
???

??? What is SCD Type 2 and where did you use it?
It keeps history by adding a new row for each change, with valid-from and valid-to dates, instead of overwriting. I used it for customer segment and address. If a customer moves from MASS to AFFLUENT, a report on spend in March still shows MASS.
???

??? What is a surrogate key and why use one in Gold?
It is a key you generate (1, 2, 3 and so on) instead of using the source system's id. You need it because history makes the natural id repeat across versions, because different sources call the same customer different things, because source keys can change in a migration, and because integers join faster. A fact table stores the surrogate key of the version that was current at the time of the event.
???

??? A customer disputes a card payment and the bank reverses it. How should reports treat it?
The reversed row must stay in the data, because the bank has to prove what happened. But if daily revenue counts it, income is overstated. So Silver marks reversals with a flag, `is_countable`, and every Gold measure filters on it. In the project that excluded 5,008 reversed transactions from about 1.02 million rows.
???

??? How do you stop a joint account balance being counted twice?
A bridge table between accounts and customers carries an allocation factor: 1 for a sole holder, 0.5 for two holders. The factors for one account add back to 1, so totals do not double. The check is that the sum of the factors equals the number of accounts, not the number of holder rows.
???

??? Why a Warehouse for Gold and a Lakehouse for Silver?
Silver is built with PySpark and files, which suits a lakehouse. Gold is a set of dimensional tables queried with T-SQL by analysts, which suits a Warehouse. Both store Delta tables in OneLake, so the semantic model can read them without copying.
???

??? What does the semantic model give you that the Gold tables do not?
One definition of every number. The Gold tables are correct, but three analysts can still sum the wrong column and get three revenue figures. The model defines relationships once, defines measures such as Net Amount with the countable filter inside, and renames and hides technical columns.
???

??? What is Direct Lake and why use it?
Power BI reads the Delta tables directly in OneLake, so there is no scheduled import and no second copy of the data. Reports are fast and see fresh data once the tables are updated.
???

??? A card authorisation and a transaction sound the same. What is the difference?
The authorisation is the moment the card is presented and the bank says yes or no. The transaction appears later, sometimes days later, when it settles in the core banking system. The stream answers "should we allow this?" and the batch table records "what we allowed". They belong in different paths: streaming into an Eventhouse, batch through the medallion.
???

??? Why KQL for the stream and not SQL?
KQL is built for time-based questions on event data: you start with the table, pipe it through steps and use time functions such as `ago(1m)`. An Eventhouse is optimised for this. SQL and PySpark are better for the batch layers.
???

??? Pick one thing that went wrong in the build and how you fixed it.
Strong answers name a real error. Examples from the labs: the PostgreSQL connection used `localhost`, which resolved to an IPv6 address, so the fix was `127.0.0.1`; a Copy activity that flattened a JSON array and kept only the first note per complaint, so Bronze lost data that Silver could not recover; and a password typo that the simulator kept until restart. The lesson: the ingestion layer decides what every layer above can do.
???

## Scenario practice

Scenarios are short problems. Think first, then check the idea below each one.

??? Scenario: the nightly run succeeded but yesterday's changes are missing for one table.
Check the control table for that table: is it active, is the watermark column correct, and did the watermark move past rows that were committed later than the load? Then look at the run log for rows copied. If the source updates `updated_at` in a trigger, confirm the trigger still exists. Fix the cause, then reset the watermark for that table only and rerun.
???

??? Scenario: Silver shows the same customer twice.
Check which de-duplication rule the table uses, the key columns passed to it, and whether `updated_at` is null for some rows. Look at the tie-breaker column. Count rows per key before and after the rule to prove the fix.
???

??? Scenario: the Power BI total for a month does not match finance.
Compare the measure with the Gold query, then the Gold query with Silver. The usual causes are reversed transactions included, a joint account counted twice, or a customer segment taken as it is now instead of as it was then. Each has a known fix in this design.
???

??? Scenario: a new source arrives, a daily CSV from a partner. Where does it go?
Land the raw file in a Bronze folder, log it so each file loads once, load it as a Bronze table with the source file name, then write a Silver notebook with explicit types and flags. Add a dimension or fact in Gold only if the business needs it.
???

## Where to go next

- Re-run the project with your own twist: add a source, or a new dimension.
- Write the pitch in your own words and record yourself saying it.
- Read the other interview scenarios in this section.
