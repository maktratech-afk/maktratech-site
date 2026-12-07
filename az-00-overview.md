---
title: Project 2 overview: insurance claims platform on Azure
tag: Project
date: 2026-12-07
summary: The business problem, the architecture and the full lesson map for a nightly claims settlement platform with ADF, Databricks, Synapse and Power BI.
---

## What you will build

A nightly **claims settlement and reconciliation platform** for an insurance company, on Azure. Partners (a bank, a medical administrator, repair shops) send files every night. Your platform waits until the delivery is complete, loads it, reconciles it against the claims system, builds a lakehouse with Bronze, Silver and Gold layers, and serves a star schema to Power BI.

![The platform you will build](img/az-arch.png)

## Who this is for

You do not need to know Azure. If you can read a SQL query you can follow every lesson. Each lesson starts with a prerequisites list, explains each term the first time it appears, and ends with questions you can be asked in an interview.

## The lessons, in order

| # | Lesson | You learn |
|---|---|---|
| 1 | Cost control | Set a budget alert so the labs never surprise you |
| 2 | Storage, ADLS Gen2, security | Where files live and who can read them |
| 3 | Events | Run code when a file arrives |
| 4 | The source database | PostgreSQL and a small claims portal that creates live data |
| 5 | Metadata-driven ingestion | One pipeline that loads any number of tables |
| 6 | Incremental load (CDC) | Load only what changed, using a watermark |
| 7 to 11 | Partner settlement intake | Five parts: the whole nightly Data Factory pipeline |
| 12 to 14 | Databricks lakehouse | Bronze, Silver, tests and Gold |
| 15 | Bridge tables | Many-to-many relationships in a star schema |
| 16 | Databricks job inside Data Factory | One schedule runs everything |
| 17 | Synapse serverless SQL | Query Gold with plain T-SQL |
| 18 | Power BI on Gold | The report |
| 19 | Run it like a real project | Schedule, security, monitoring, handover |
| 20 | Interview story | Pitch and practice questions |

## What you need before lesson 1

- A laptop (Windows or macOS) with at least 8 GB of memory and an internet connection
- An email address for an Azure free account (a credit or debit card is needed for sign-up verification; the labs are designed to cost very little, and lesson 1 shows how to stay safe)
- About 30 to 40 hours in total. Each lesson says how long it takes in your own pace. Do one lesson per sitting.

> Warning: Create the budget alert in lesson 1 before you create any other resource.

## The business problem

### The summary

SecureShield pays most claims through external partners: a bank executes claim payments, a third-party administrator (TPA) settles medical claims, and a network of auto repair shops invoices repair work. Each partner sends nightly files. Before this project, Finance Operations downloaded the files, combined them in Excel, and compared them with the claims system by hand. The process took four to five hours each morning, missed returned payments and duplicates, and kept no reliable history.

The Claims Settlement & Reconciliation Data Platform automates the process on Azure. Partner files are received, validated, loaded, and reconciled against SecureShield claims every night. Exceptions are ready for Finance Operations before 7:00 AM. All files are kept in a lakehouse with full history, and management reporting runs on a star schema in Power BI.

| Outcome | Before | After |
|---|---|---|
| Reconciliation effort | 4–5 hours of manual work every morning | Automated; Finance Operations reviews exceptions only |
| Exceptions ready by | 11:00 AM or later | Before 7:00 AM |
| Returned and duplicate payments | Often missed | Flagged automatically every night |
| Data quality visibility | None | Every rejected or flagged row recorded with a reason code |
| History | Spreadsheets on shared drives | Every partner file kept and queryable |
| Late or missing partner files | Noticed by users | Pipeline waits for the manifest and alerts on timeout |

### Business background and problem statement

### Problems identified during discovery

| # | Problem | Business impact |
|---|---|---|
| P1 | Partner files arrive at different times; processing started before all files arrived | Partial data reconciled; repeated manual reruns |
| P2 | Reconciliation done manually in Excel | High effort, errors, delays, key-person dependency |
| P3 | Bank payments returned days later were not linked back to the original payment | Claimants not re-paid on time; complaints |
| P4 | Duplicate payment lines and corrected resends in partner files | Risk of double payment and wrong totals |
| P5 | Formatting problems in partner files (currency symbols, mixed date formats, placeholders) | Loads failed or values were silently wrong |
| P6 | Files from unregistered partners mixed with valid files | Unknown data entered reports |
| P7 | No single history of partner settlements | No trend reporting for provider approval rates, repair costs, or return rates |
| P8 | No audit trail of what was received, loaded, and rejected | Audit findings from Internal Audit |

### Objectives

- Process all partner files automatically every night with a 7:00 AM service level
- Start processing only when a partner delivery is complete
- Reconcile every partner record against SecureShield claims and classify it
- Reject or flag bad data without stopping the nightly run, and record every rejected row
- Keep every partner file and build analytics with full history
- Provide a governed star schema for Finance, Claims, and Partner Management reporting

### Scope

| In scope (Phase 1) | Out of scope / Phase 2 |
|---|---|
| Bank, TPA, and Repair partner feeds | Salvage and recovery vendor feed (quarantined until onboarded) |
| Claims system (PostgreSQL) ingestion | Policy Administration System, CRM, reinsurance, commissions (designed, Phase 2) |
| Operational reconciliation in Azure SQL | Automated payment re-issue |
| Lakehouse Bronze, Silver, Gold in Databricks | Real-time streaming of portal events |
| Synapse serverless SQL and Power BI | Machine learning fraud models |
| Monitoring, alerting, runbook | Automated CI/CD to production (manual promotion in Phase 1) |

### Source system inventory

| ID | Source | Technology | Data | Frequency | Method | Status |
|---|---|---|---|---|---|---|
| S01 | Claims Administration System | PostgreSQL (on-premises) | customers, agents, policies, claims, payments | Nightly + incremental | ADF via self-hosted IR | Implemented |
| S02 | Bank payment confirmations | CSV + manifest | Payments cleared or returned | Nightly | Partner drop to ADLS landing | Implemented |
| S03 | TPA medical settlements | CSV + manifest | Billed and approved amounts per claim | Nightly | Partner drop to ADLS landing | Implemented |
| S04 | Auto repair network invoices | CSV + manifest | Labor, parts, total per invoice | Nightly | Partner drop to ADLS landing | Implemented |
| S05 | Salvage and recovery vendor | CSV | Recovery amounts | Nightly | Quarantined until onboarded | Implemented (quarantine) |
| S06 | Customer claims portal | Web app events | New claim submissions | Event-driven | Event Grid + Azure Function | Implemented |
| S07 | Fraud risk scoring | Azure Function (CheckClaimRisk) | Risk score per claim | On demand | ADF Azure Function activity | Implemented |
| S08 | Policy Administration System | SQL Server (on-premises) | Policies, coverages, premiums | Nightly incremental | ADF via self-hosted IR | Designed (Phase 2) |
| S09 | CRM | Salesforce REST API | Customer contacts and cases | Daily | ADF REST connector | Designed (Phase 2) |
| S10 | Reinsurance bordereaux | CSV via SFTP | Ceded premiums and claims | Monthly | ADF SFTP connector | Designed (Phase 2) |
| S11 | Agent commissions | Excel on SharePoint | Commission rates and payouts | Monthly | ADF SharePoint/Excel | Designed (Phase 2) |
| S12 | Provider and shop reference data | Business-maintained list | Approved provider names | On change | Reference table | Implemented (in notebook); table in Phase 2 |

### Solution architecture

### 

### Azure resource inventory (development environment)

| Resource | Name | Purpose |
|---|---|---|
| Resource group | `rg-insurance-dev` | All project resources |
| ADLS Gen2 | `insuranceadls26` | Containers: bronze, settlements, lakehouse, synapse |
| Key Vault | `insurance-kv-dev` | Database passwords and connection secrets |
| Data Factory | `adf-insurance-dev-sep26` | Ingestion and orchestration; Git-integrated |
| Self-hosted IR | SHIR on the claims database host | Access to on-premises PostgreSQL |
| Azure SQL Database | Finance database (free tier, serverless) | Operational staging and reconciliation |
| Azure Function | CheckClaimRisk | Fraud risk scoring |
| Databricks | `dbw-insurance-dev` | Lakehouse processing (Unity Catalog) |
| Synapse Analytics | `syn-insurance-dev-26` | Serverless SQL over Gold |
| Power BI | Workspace and semantic model | Reporting |

### Environments

| Environment | Purpose | Status |
|---|---|---|
| Development | Build and unit testing | Implemented |
| QA | Integration testing and UAT | Designed (Phase 2) |
| Production | Live nightly processing | Designed (Phase 2) |

### Data lake design

| Container / folder | Contents | Retention |
|---|---|---|
| `bronze/` | Raw extracts from the claims database (metadata-driven ingestion) | 7 years |
| `settlements/landing/yyyy/MM/dd/` | Partner files as delivered; partners have write access here only | Until processed |
| `settlements/archive/yyyy/MM/dd/` | Processed partner files and manifests | 7 years |
| `settlements/quarantine/yyyy/MM/dd/` | Files from unknown partners | Until reviewed |
| `settlements/outbound/yyyy/MM/dd/` | `_PROCESSED_yyyyMMdd.ctl for downstream teams` | 1 year |
| `settlements/copy_logs/` | Rows skipped during the SQL load, with reasons | 1 year |
| `lakehouse/insurance/` | Bronze and Silver managed Delta tables | 7 years |
| `lakehouse/gold/<table>` | Gold external Delta tables (fixed paths for Synapse) | Rebuilt nightly |

### Pipeline inventory

| ID | Pipeline | Source → target | Trigger | Status |
|---|---|---|---|---|
| PL01 | `PL_Bronze_Ingestion` | Claims DB tables → ADLS bronze (metadata-driven: Lookup + ForEach) | Nightly | Implemented |
| PL02 | `PL_Claims_Incremental` | Claims DB → ADLS bronze, watermark-based incremental load with run log | Nightly | Implemented |
| PL03 | Claims change data capture | Claims DB changes → ADLS | Scheduled | Implemented |
| PL04 | Claim risk scoring | New claims → Azure Function CheckClaimRisk | Event Grid on file arrival | Implemented |
| PL05 | `PL_Settlement_Intake + PL_Settlement_Intake_File` | Partner files → Azure SQL, archive, Databricks job | Nightly 2:00 AM | Implemented (detailed in section 9) |
| PL06 | `job_settlement_lakehouse (Databricks)` | Archive → Bronze → Silver → tests → Gold | Called by PL05 | Implemented |
| PL07 | `PL_Policy_Ingestion` | Policy Admin (SQL Server) → Bronze, incremental on modified date | Nightly | Designed (Phase 2) |
| PL08 | `PL_CRM_Customers` | Salesforce REST → Bronze (JSON), paginated | Daily | Designed (Phase 2) |
| PL09 | `PL_Reinsurance_Bordereaux` | SFTP CSV → landing → Bronze | Monthly | Designed (Phase 2) |
| PL10 | `PL_Agent_Commissions` | SharePoint Excel → Bronze | Monthly | Designed (Phase 2) |

## Check yourself

Try to answer each question before you open it.

??? In one sentence, what problem does this platform solve?
Finance used to spend four to five hours every morning downloading partner files, combining them in Excel and comparing them with the claims system by hand. The platform does this every night automatically, so exceptions are ready before 7:00 AM and nothing is missed.
???

??? Why does the pipeline wait for a manifest file before loading?
Partners send the data files first and a small control file last. The control file lists every file and its row count, so its arrival proves the delivery is complete. Without it you can reconcile half a delivery and then have to rerun.
???
