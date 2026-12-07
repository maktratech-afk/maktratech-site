---
title: Run it like a real project: operations and handover
tag: Project
date: 2026-12-07
summary: Pipeline design, schedule, security, monitoring, testing, cost, limits and the glossary.
---

## Prerequisites

- Lessons 1 to 19 done, or at least read
- No new resources are created in this lesson

## Who does what

### Stakeholders and teams

| Team | Role in the project |
|---|---|
| Finance Operations | Business owner; daily users of reconciliation exceptions; UAT sign-off |
| Claims Operations | Owners of the claims system and claim status definitions |
| Partner Management | Owns partner relationships and file specifications; follows up on rejected data |
| Data & Analytics Engineering | Design and build of pipelines, lakehouse, and data model (project delivery team) |
| BI & Reporting | Power BI semantic model and reports |
| Cloud Platform | Azure subscriptions, networking, resource provisioning, cost governance |
| Information Security | Access model, secrets management, security review |
| QA | Test planning, data validation, regression testing |
| Data Platform Support | Receives this handover; runs and supports the platform |

### RACI

| Activity | Data Eng. | BI | Finance Ops | Partner Mgmt | Cloud Platform | InfoSec | Support |
|---|---|---|---|---|---|---|---|
| Partner file specification | C | I | C | A/R | I | I | I |
| Pipelines and lakehouse build | A/R | C | I | I | C | C | I |
| Reconciliation rules | R | I | A | C | I | I | I |
| Semantic model and reports | C | A/R | C | I | I | I | I |
| Access and secrets | R | I | I | I | C | A | I |
| Nightly operations | C | I | I | I | I | I | A/R |

R = Responsible, A = Accountable, C = Consulted, I = Informed.

## Detailed design of the nightly pipeline

### Detailed design: Settlement intake pipeline (PL05)

### Flow

```text
UNTIL_WaitForManifest (Get Metadata + Set Variable + Wait; timeout) --fail--> FAIL_NoPartnerFiles
 -> GM_ListFiles (child items) -> FILTER_CsvFiles (.csv only)
 -> FOREACH_File (sequential)
       EXEC_ProcessFile -> PL_Settlement_Intake_File
            SWITCH_Partner on file prefix
               BANK   -> COPY_Bank   -> stg.bank_settlement
               TPA    -> COPY_Tpa    -> stg.tpa_settlement
               REPAIR -> COPY_Repair -> stg.repair_invoice
               Default-> COPY_ToQuarantine -> DEL_FromLanding
       AV_ProcessedFile (collect file names)
 -> SV_RunSummary -> COPY_ClaimsRef (PostgreSQL -> fin.claims_ref)
 -> SP_Reconcile (fin.usp_reconcile_settlements)
 -> COPY_ProcessedFile (outbound control file)
 -> COPY_ToArchive -> DEL_Landing
 -> DBX_RunLakehouseJob (Databricks job)
```

### Parameters and variables

| Name | Type | Purpose |
|---|---|---|
| `runDate` | Pipeline parameter (String) | Processing date; set by the trigger from the scheduled time; drives every folder and file name |
| `manifestFound` | Variable (Boolean) | Loop condition for the manifest wait |
| `processedFiles` | Variable (Array) | File names processed in the run; passed to the stored procedure |
| `runSummary` | Variable (String) | One-line summary used in notifications |

### Linked services and datasets

| Object | Type | Notes |
|---|---|---|
| `LS_AzureSQL_Finance` | Azure SQL | Password from Key Vault secret |
| ADLS linked service | ADLS Gen2 | Managed identity |
| PostgreSQL linked service | PostgreSQL via SHIR | Claims database |
| `LS_Databricks` | Azure Databricks | Managed identity; Contributor on the workspace |
| `DS_ADLS_Folder, DS_ADLS_File_Binary` | Binary | List, check, move, delete files |
| `DS_ADLS_CSV` | DelimitedText | Read partner files |
| `DS_ADLS_ControlFile` | DelimitedText (pipe, no header) | Outbound control file |
| `DS_AzureSQL_Table` | Azure SQL (parameterised) | Staging tables and queries |

### Partner file contract

| Partner | File | Columns | Delivery |
|---|---|---|---|
| Bank | `BANK_yyyyMMdd.csv` | bank_ref, payment_id, claim_id, amount, settlement_date, status | By 1:30 AM |
| TPA | `TPA_yyyyMMdd.csv` | tpa_ref, claim_id, provider_name, billed_amount, approved_amount, service_date | By 1:30 AM |
| Repair network | `REPAIR_yyyyMMdd.csv` | invoice_no, claim_id, shop_name, labor_amount, parts_amount, total_amount, invoice_date | By 1:30 AM |
| All | `_MANIFEST_yyyyMMdd.ctl` | file_name/row_count; delivered last | After data files |

Agreed format: comma-delimited with header row, dates yyyy-MM-dd, amounts without currency symbols. Values outside the contract are rejected or flagged and returned to the partner through Partner Management.

### Error handling and reliability

| Scenario | Handling |
|---|---|
| Manifest not received by cutoff | Until loop times out; Fail activity raises NO_MANIFEST; email alert |
| Unknown partner file | Switch default branch moves it to quarantine |
| Value cannot be converted for SQL | Fault tolerance skips the row; row and reason logged (Reliable mode) to copy_logs/ |
| Serverless database resuming | Retry 2 × 60 seconds on copy and stored procedure activities |
| Rerun of the same day | Pre-copy delete by source file in staging; stored procedure deletes and rebuilds results for the run’s files |
| Archive copy fails | Delete from landing runs only on success, so files are never lost |

### Reconciliation rules (fin.usp_reconcile_settlements)

| Status | Rule |
|---|---|
| DUPLICATE | Same reference received more than once |
| NO_CLAIM | Claim ID not found in SecureShield claims |
| RETURNED | Bank returned the payment |
| INVALID | Approved more than billed (TPA); total not equal to labor plus parts (Repair) |
| OVER_LIMIT | Partner amount more than the claim amount |
| MATCHED | All checks passed |

The procedure also writes one row per file to fin.file_audit (file, partner, rows loaded, LOADED or QUARANTINED).

## Lakehouse and serving

### Lakehouse design (Databricks, Unity Catalog)

| Layer | Objects | Load pattern | Status |
|---|---|---|---|
| Bronze | `insurance.bronze.bank_settlement, tpa_settlement, repair_invoice` | `COPY INTO, append-only, all columns text, lineage columns` | Implemented |
| Silver | `insurance.silver.* (PySpark)` | Type conversion, standardisation, data quality codes, latest version per key | Implemented (full rebuild) |
| Tests | `03_silver_tests` | 81 rule-based Bronze-vs-Silver tests; job stops on failure | Implemented |
| Gold | 4 dimensions, 4 facts, PK/FK constraints | Rebuilt nightly; external Delta at fixed paths | Implemented |

### Gold star schema

| Table | Grain |
|---|---|
| `dim_date` | One row per calendar day, plus Unknown (-1) |
| `dim_partner` | One row per partner feed |
| `dim_provider` | One row per TPA provider (hash key), plus Unknown |
| `dim_repair_shop` | One row per repair shop (hash key), plus Unknown |
| `fact_bank_payment` | One valid bank payment |
| `fact_tpa_settlement` | One valid TPA settlement |
| `fact_repair_invoice` | One valid repair invoice |
| `fact_data_quality_issue` | One error or warning on a Silver record |

### Data quality codes

| Type | Codes |
|---|---|
| Errors | MISSING_/INVALID_CLAIM_ID, MISSING_/INVALID_AMOUNT, NEGATIVE_AMOUNT, MISSING_/INVALID_SETTLEMENT_DATE, INVALID_STATUS, APPROVED_MORE_THAN_BILLED, SERVICE_DATE_AFTER_FILE_DATE, TOTAL_MISMATCH |
| Warnings | UNKNOWN_PROVIDER, PARTS_AMOUNT_DERIVED, ZERO_AMOUNT_INVOICE |

### Serving layer

| Consumer | Access path | Notes |
|---|---|---|
| Finance Operations | Azure SQL fin.settlement_ledger, fin.file_audit | Daily exception review |
| BI & Reporting (Databricks-first) | Power BI → Databricks SQL warehouse | Relationships imported from PK/FK |
| SQL users and tools | Synapse serverless gold_db views | No Databricks access required; pay per query |
| Management | Power BI reports on the semantic model | Cleared vs returned, approval rate, repair cost, data quality |

## Schedule, security, monitoring and runbook

### Schedule and service levels

| Time | Event |
|---|---|
| by 1:30 AM | Partners deliver files and manifests |
| 2:00 AM | Trigger starts PL05; waits up to the cutoff for each manifest |
| ~2:30 AM | Azure SQL reconciliation complete; files archived |
| ~3:00 AM | Databricks job complete; Gold rebuilt |
| 6:00 AM | Power BI scheduled refresh |
| 7:00 AM | SLA: exceptions and reports available |

### Security and access

| Area | Implementation |
|---|---|
| Secrets | Azure Key Vault; no passwords in pipelines or notebooks |
| Service identities | Data Factory and Synapse managed identities; Databricks access connector |
| Storage access | RBAC roles (Storage Blob Data Contributor / Reader) per identity |
| Lakehouse governance | Unity Catalog storage credential and external locations; table-level grants |
| Partner access | Write access to landing/ only |
| Network | Public endpoints with firewall rules in development; private endpoints designed for production (Phase 2) |

### Monitoring, alerting, and runbook

### Alerts

| Alert | Source | Recipient |
|---|---|---|
| Pipeline failure | Azure Monitor alert ALR_Settlement_Failed | Data Platform Support |
| Databricks task failure | Job email notification | Data Platform Support |
| Partial load (rows skipped) | Manifest vs fin.file_audit comparison | Partner Management (Phase 2: automated) |

### Runbook

| Symptom | Likely cause | Action |
|---|---|---|
| `FAIL_NoPartnerFiles / NO_MANIFEST` | Partner delivery late or missing | Check landing folder; contact Partner Management; rerun with runDate when files arrive |
| `SqlFailedToConnect timeout` | Database resuming from pause | Retry handles it; rerun if retries exhausted |
| File PARTIAL in audit check | Rows skipped by fault tolerance | Review copy_logs/; partner resends; reprocess |
| `silver_tests task failed` | Silver rule or type change | Open test report; fix notebook; use **Repair run** |
| Synapse Invalid object name | Query run in master | Use database gold_db |
| Reprocess a day | Correction from partner | Copy files from archive/yyyy/MM/dd to landing/yyyy/MM/dd; run PL05 with that runDate |
| Pipeline deleted or broken | Human error | Restore JSON from GitHub history |

## Testing, cost, limits and next steps

### Testing and acceptance

| Level | Coverage | Result |
|---|---|---|
| Unit | Activity-level debug runs; notebook cell checks | Passed |
| Data validation | 81 automated Bronze-vs-Silver tests; Gold vs Silver count and amount reconciliation; orphan and duplicate key checks | Passed |
| Integration | Three-night end-to-end run (clean night, bad-data night, normal night with status update) | Passed |
| UAT | Finance Operations review of exception statuses and report totals | Signed off |

### Cost management

- Monthly budget with 50% and 80% email alerts on the subscription
- Serverless and auto-stop compute only; no dedicated Synapse or Spark pools
- Single-node Databricks compute with 15-minute auto-termination; SQL warehouse auto-stop
- Lesson recorded: SFTP enabled on a storage account and a premium file share generated most of the first month’s cost; both removed and added to the cost checklist

### Known limitations and technical debt

| Item | Current state | Planned improvement |
|---|---|---|
| Silver load | Full rebuild from Bronze each night | Incremental Delta MERGE |
| Bronze load | COPY INTO scans the whole archive | Load only the run-date folder; pass runDate from ADF to the job |
| Dimensions | Type 1 (current values) | SCD Type 2 for provider and shop |
| Provider reference list | Defined in the notebook | Business-maintained reference table |
| Partial-load alert | Manual manifest comparison | Automated check and alert in PL05 |
| Deployment | Manual promotion | CI/CD with ARM templates and Databricks Asset Bundles |

### Roadmap (Phase 2)

- Onboard Policy Administration, CRM, reinsurance, and commissions sources (PL07–PL10)
- Salvage vendor onboarding (remove from quarantine)
- Streaming of claims portal events with Event Hubs and Structured Streaming
- QA and Production environments with CI/CD
- Row-level security for Finance and Claims audiences in Unity Catalog and Power BI
- Evaluation of Microsoft Fabric (OneLake shortcuts and Direct Lake) for the serving layer

## Naming and glossary

### Appendix A: Naming conventions

| Object | Convention | Example |
|---|---|---|
| Pipeline | `PL_<Subject>` | `PL_Settlement_Intake` |
| Activity | `<TYPE>_<Purpose>` | `COPY_Bank, GM_ListFiles, SP_Reconcile` |
| Linked service | `LS_<Type>_<Name>` | `LS_AzureSQL_Finance` |
| Dataset | `DS_<Store>_<Shape>` | `DS_ADLS_CSV` |
| Trigger | `TR_<Frequency>_<Subject>` | `TR_Nightly_Settlement` |
| Gold tables | `dim_ / fact_ prefix` | `fact_tpa_settlement` |

### Appendix B: Glossary

| Term | Meaning |
|---|---|
| TPA | Third-party administrator that settles medical claims on behalf of the insurer |
| Manifest / control file | File sent last by a partner listing each data file and its row count |
| Reconciliation | Comparing partner records with SecureShield claims and classifying each record |
| Medallion architecture | Bronze (raw), Silver (clean), Gold (business-ready) layers |
| SHIR | Self-hosted integration runtime for on-premises sources |

## Check yourself

Try to answer each question before you open it.

??? How does support know the nightly run worked?
The runbook in this lesson lists the checks. Start with the Monitor hub run status, then the _PROCESSED control file and the data-quality counts for the day.
???
