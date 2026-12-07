---
title: Fabric overview: what it is, why it exists and how it is organised
tag: Project
date: 2026-12-07
summary: The platform explained from first principles, with OneLake, capacity, workspaces, items and a comparison with other clouds.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson 1 done: you can sign in to Fabric and the trial is active
- No technical knowledge is needed. This lesson is reading only.

## 1. What is Microsoft Fabric?

Microsoft Fabric is an **end-to-end data and analytics platform delivered as Software as a Service (SaaS)**. Data integration, data engineering, data warehousing, data science, real-time analytics, operational databases, and Power BI reporting all run in one product, on one copy of the data, with one security model and one bill.

| Fact | Detail |
|---|---|
| Vendor | Microsoft |
| Announced / generally available | May 2023 / November 2023 |
| Delivery model | SaaS: used in a browser at app.fabric.microsoft.com; no servers or clusters to manage |
| Storage | OneLake, a single data lake per organisation, storing tables in open Delta Parquet format |
| Pricing model | Capacity (F SKUs) shared by all workloads, paid by the hour or reserved; Power BI licences for report users |
| Built from | Azure Data Factory, Azure Synapse Analytics, Power BI, and Azure Data Explorer, rebuilt on one platform |

**Simple way to remember:** Microsoft 365 put Word, Excel, Outlook, and Teams in one subscription with one login. Fabric does the same for data tools.

## 2. Why Fabric is needed

### 2.1 Situation

A bank builds its analytics platform on Azure Platform as a Service (PaaS) products. Every product is created, secured, and paid for separately:

| Need | Separate service | Separate work |
|---|---|---|
| Ingest data | Azure Data Factory | Integration runtime, linked services, own monitoring |
| Store raw data | ADLS Gen2 | Storage account, networking, access keys |
| Transform with Spark | Azure Databricks | Workspace, clusters, cluster policies, own bill |
| Warehouse | Azure Synapse dedicated SQL pool | Data copied in again; pause and resume to control cost |
| Streaming | Event Hubs + Stream Analytics | Two more services to wire together |
| Reports | Power BI | Data imported again into datasets |

### 2.2 Challenges

| Challenge | Impact |
|---|---|
| Data copied many times | Lake, warehouse, and Power BI each hold a copy: more storage, more pipelines, numbers out of sync |
| Integration effort | Engineers spend weeks connecting services, managing keys, networks, and runtimes |
| Many security models | Permissions are set separately in each service; audits are hard |
| Many bills | Cost is spread over six services and hard to predict |
| Skills silos | Each tool needs its own specialist |

### 2.3 What Fabric changes

![Figure 1: Assembling services vs one SaaS platform](img/p01a-1.png)

| Benefit | What it means for the bank |
|---|---|
| One copy of data (OneLake) | Spark, SQL, KQL, and Power BI read the same Delta tables; no copying between tools |
| SaaS | No clusters, servers, or upgrades to manage; start in minutes |
| One capacity | All workloads draw from one pool of compute and one bill |
| One security and governance model | Entra ID, workspace roles, OneLake security, Purview lineage across everything |
| Direct Lake for Power BI | Reports read Delta tables directly; no import refresh of large models |
| AI built in | Copilot and data agents in every workload |

## 3. Fabric architecture

![Figure 2: Fabric workloads on a shared foundation](img/p01a-2.png)

| Layer | What it does |
|---|---|
| Workloads | Role-based experiences (Data Factory, Data Engineering, Data Warehouse, and so on). Each offers its own items. |
| Copilot and AI | AI assistance for writing code, SQL, DAX, and reports; agents that answer questions over data |
| OneLake | One logical lake per tenant. All items store data here in Delta Parquet, so every engine can read it. |
| Security and governance | Entra ID sign-in, workspace roles, OneLake security, Purview, the OneLake catalog, lineage |
| Capacity | The compute (F SKU) that runs everything; measured in capacity units (CU) |

## 4. OneLake

![Figure 3: OneLake stores data once for every engine](img/p01a-3.png)

- **One lake per tenant:** created automatically; no storage accounts to provision.
- **Open format:** tables are Delta Parquet, so data is not locked into one engine.
- **One copy, many engines:** a table written by a Spark notebook can be queried with T-SQL, KQL, or Power BI without copying.
- **Shortcuts:** point to data in ADLS Gen2, Amazon S3, Google Cloud Storage, or another workspace and use it in place.
- **Mirroring:** keeps a near real-time replica of an operational database (for example Azure SQL Database or Snowflake) in OneLake without building pipelines.

## 5. How Fabric is organised

![Figure 4: Tenant, capacity, workspace, and items](img/p01a-4.png)

| Level | What it is | In our project |
|---|---|---|
| Tenant | The organisation in Microsoft Entra ID; one OneLake per tenant | The tenant created with the Azure account |
| Domain | Optional business grouping of workspaces (for example Retail, Finance) | Not used |
| Capacity | Pool of compute (F2 to F2048, or trial) that workspaces run on | Fabric trial capacity |
| Workspace | Container for items; unit of access control and deployment | ws-bank-dev, ws-bank-test |
| Item | A Fabric object: lakehouse, pipeline, notebook, report, and so on | lh_bronze, pl_master_daily, … |

### 5.1 Capacity and cost

- Capacity sizes are called **F SKUs**: F2, F4, F8 … F2048. The number is the capacity units (CU).
- All workloads in workspaces on that capacity share its CUs; heavy jobs borrow capacity and repay it over time (smoothing).
- Pay-as-you-go capacity can be **paused** when not in use; reserved capacity is cheaper for constant use.
- Storage in OneLake is billed separately from compute.
- The 60-day **trial** gives a trial capacity with access to all workloads.

## 6. Workloads and items

An **item** is anything you create in a workspace. The table lists the main items for each workload and where they are used in this course.

| Workload | Purpose | Main items | Module |
|---|---|---|---|
| Data Factory | Move and orchestrate data | Data pipeline, Copy job, Dataflow Gen2, Apache Airflow job | 4, 5, 8 |
| Data Engineering | Spark processing on the lakehouse | Lakehouse, Notebook, Spark job definition, Environment | 2, 6 |
| Data Warehouse | T-SQL warehouse on Delta tables | Warehouse, SQL analytics endpoint | 2, 7 |
| Data Science | Machine learning | ML model, Experiment, Notebook | Overview |
| Databases | Operational (transactional) databases | SQL database, Cosmos DB, Mirrored database | 4 |
| Real-Time Intelligence | Streaming and event data | Eventstream, Eventhouse / KQL database, KQL queryset, Real-Time Dashboard, Activator | 9 |
| Power BI | Business intelligence | Semantic model, Report, Dashboard, App | 10 |
| IQ (preview) | Business meaning and AI agents | Ontology, Data agent, Graph, Plan | Overview |

### 6.1 Platform features used across workloads

| Feature | Purpose | Module |
|---|---|---|
| On-premises data gateway | Secure access to data in a private network or on a laptop | 3 |
| Shortcuts and mirroring | Use external data without copy pipelines | 5 |
| Monitoring hub | Track pipeline, notebook, and refresh runs | 8 |
| Workspace roles, OneLake security, RLS | Control who sees what | 11 |
| Git integration, deployment pipelines, variable library | Source control and Dev → Test promotion | 12 |
| Capacity Metrics app | Monitor capacity usage and cost | 13 |

## 7. Choosing where to store data

| Item | Best for | Main language | Our use |
|---|---|---|---|
| Lakehouse | Files and tables at any scale, data engineering, semi-structured data | PySpark, Spark SQL | Bronze and Silver |
| Warehouse | Modelled data for reporting with full T-SQL (insert, update, procedures) | T-SQL | Gold star schema |
| Eventhouse (KQL database) | Streaming events, logs, time series; second-level latency | KQL | Card authorisations |
| SQL database | Operational, transactional data for applications | T-SQL | Pipeline control table |

## 8. Fabric compared with AWS, Azure, and GCP

### 8.1 Equivalent services

| Function | Microsoft Fabric | Azure (PaaS) | AWS | Google Cloud |
|---|---|---|---|---|
| Data lake storage | OneLake | ADLS Gen2 | Amazon S3 | Cloud Storage |
| Ingestion / orchestration | Data pipelines, Copy job, Dataflow Gen2 | Azure Data Factory | AWS Glue, Step Functions, MWAA | Cloud Data Fusion, Cloud Composer |
| Spark processing | Notebooks, Spark job definitions | Azure Databricks, Synapse Spark | Amazon EMR, AWS Glue | Dataproc |
| Data warehouse | Warehouse | Synapse dedicated SQL pool | Amazon Redshift | BigQuery |
| Streaming | Eventstream, Eventhouse | Event Hubs, Stream Analytics, Data Explorer | Kinesis, Amazon MSK | Pub/Sub, Dataflow |
| Machine learning | Data Science workload | Azure Machine Learning | Amazon SageMaker | Vertex AI |
| BI / reporting | Power BI (built in) | Power BI | Amazon QuickSight | Looker |
| Governance / catalog | OneLake catalog, Purview | Microsoft Purview | AWS Lake Formation, DataZone | Dataplex |

### 8.2 Key differences

|  | Microsoft Fabric | AWS / Azure PaaS / GCP data services |
|---|---|---|
| Operating model | SaaS: one product, ready in minutes | PaaS: separate services that you provision and connect |
| Storage | One lake for all workloads, open Delta format | Separate storage per service; data often copied |
| Billing | One capacity shared by all workloads | Each service billed separately |
| Security | One model across workloads | Configured per service (IAM policies, roles, keys) |
| BI integration | Power BI native, Direct Lake on OneLake tables | BI tool connected as a separate product |
| Flexibility | Less low-level control of infrastructure | Full control of clusters, networking, tuning |
| Best fit | Organisations using Microsoft 365, Azure, and Power BI | Organisations standardised on that cloud, or needing deep infrastructure control |

> Note: Other platforms follow the same unified direction: AWS with SageMaker Unified Studio, Google Cloud with BigQuery as its central platform, and cross-cloud platforms such as Databricks and Snowflake. Fabric’s difference is that it is delivered as a single SaaS product with Power BI and OneLake built in.

## 9. Why Fabric skills are in high demand

| Reason | Detail |
|---|---|
| Fast adoption | Microsoft reported more than 35,000 paid Fabric customers in April 2026, up 60% year over year, with data stored in OneLake growing nearly four times in a year |
| Large installed base | Organisations already using Power BI, Microsoft 365, and Azure can adopt Fabric without a new vendor |
| Platform consolidation | Companies replace several tools and bills with one platform to reduce cost and integration effort |
| Migration demand | Azure Synapse, Data Factory, and Power BI Premium customers are moving to Fabric |
| AI readiness | Copilot, data agents, and IQ need clean, governed data in OneLake; data engineers build that foundation |
| Certifications | Microsoft Certified: Fabric Data Engineer Associate (DP-700) and Fabric Analytics Engineer Associate (DP-600) |

Source for adoption figures: Microsoft fiscal 2026 third-quarter earnings (April 2026).

## 10. What a Fabric data engineer does

| Task | Fabric skills | Module |
|---|---|---|
| Design the data model | Normalisation, star and galaxy schemas, SCD, medallion layers | 1 |
| Set up the platform | Workspaces, lakehouses, warehouse, capacity | 2 |
| Connect to sources | Gateway, connections, PostgreSQL, files, APIs | 3, 5 |
| Ingest data | Pipelines, Copy job, Dataflow Gen2, incremental loads | 4, 5 |
| Transform data | PySpark, Delta Lake, MERGE, data quality, T-SQL | 6, 7 |
| Automate | Orchestration, schedules, alerts, monitoring | 8 |
| Handle streaming data | Eventstream, Eventhouse, KQL, Activator | 9 |
| Serve the business | Semantic models, Direct Lake, reports | 10 |
| Secure and govern | Roles, RLS, OneLake security, lineage | 11 |
| Release safely | Git, deployment pipelines, variable library | 12 |
| Keep it fast and affordable | V-Order, OPTIMIZE, capacity metrics | 13 |

## 11. Key terms

| Term | Meaning |
|---|---|
| Tenant | The organisation’s Microsoft Entra ID directory; one Fabric environment and one OneLake |
| Capacity / CU | Compute purchased for Fabric, measured in capacity units |
| Workspace | Container of items with its own access and capacity assignment |
| Item | Any Fabric object: lakehouse, warehouse, pipeline, notebook, report |
| OneLake | The single, tenant-wide data lake behind every Fabric item |
| Delta Parquet | Open table format (Parquet files + transaction log) used by all Fabric engines |
| Shortcut | Pointer to data in another location, used without copying |
| Mirroring | Continuous replication of an external database into OneLake |
| Direct Lake | Power BI mode that reads Delta tables in OneLake directly |
| SQL analytics endpoint | Read-only T-SQL access automatically created for every lakehouse |
