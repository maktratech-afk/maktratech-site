---
title: How to present this Azure project in an interview
tag: Project
date: 2026-12-07
summary: A two-minute pitch and practice questions for the claims platform project.
---

## The two-minute pitch

Say this out loud until it feels natural. Change details to match what you built.

> Interview: I built a nightly claims settlement platform on Azure for an insurance carrier. Partners send bank, medical and repair files every night. Data Factory waits for a manifest so the delivery is complete, loads the files into Azure SQL, reconciles them against claims from a PostgreSQL database, archives them and starts a Databricks job. The job builds Bronze, Silver and Gold in Unity Catalog, flags every bad row with a reason and serves a star schema to Power BI and Synapse serverless. Finance gets exceptions before 7 AM instead of spending four hours in Excel.

## Likely questions

??? Walk me through the architecture end to end.
Sources are a PostgreSQL claims system and partner CSV files. Data Factory ingests with a self-hosted integration runtime, a metadata-driven control table and a watermark for changes. Partner files go landing, then quarantine or archive. Databricks loads Bronze from the archive, cleans in Silver with data-quality flags and builds a Gold star schema. Synapse serverless and Power BI read Gold.
???

??? How do you handle a partner that sends files late or never?
The pipeline starts from a manifest file that partners send last. An Until loop checks for it up to a limit, then fails with a clear error and an alert, so nobody reconciles half a delivery.
???

??? A file contains $1,250.50 in the amount column and dates in three formats. What do you do?
Bronze keeps raw text so the load cannot fail. Silver removes symbols and separators, tries each date format in turn and sets null when nothing works. A null or invalid value becomes a flagged row with a reason code, not a failure.
???

??? How do you avoid reloading everything every night?
A watermark table stores the last updated_at that was loaded. Each run reads rows newer than it, up to the current maximum, and moves the watermark only after a successful copy. An If Condition logs NO_CHANGES when nothing changed.
???

??? Why a lakehouse and not only Azure SQL?
Azure SQL holds recent operational records and rejects bad rows for finance to fix today. The lakehouse keeps every file ever received, so trends and audits work over months, and a changed rule can be applied to history by rebuilding Silver.
???

??? What would you do differently?
Make Silver an incremental MERGE, add QA and production environments with automated deployment, add the Phase 2 sources and tighten secrets and access.
???

??? What went wrong while building it and how did you fix it?
Use a real example: writing Parquet failed on the self-hosted runtime because it needed a Java runtime, so the sink was switched to delimited text. Explain the symptom, cause, fix and how you would prevent it.
???

## Practice

- Draw the architecture from memory on paper in under three minutes.
- Record the pitch and listen for numbers you cannot defend.
- Open the Monitor hub and be ready to explain one failed run.
