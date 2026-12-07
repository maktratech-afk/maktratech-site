---
title: Azure storage, ADLS Gen2, security and IAM
tag: Project
date: 2026-12-07
summary: Blob versus ADLS Gen2, access keys, SAS, managed identity, RBAC and ACLs, explained for beginners.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson 1 done (budget alert created)
- An Azure subscription and a resource group named `rg-insurance-dev`

![Blob storage compared with ADLS Gen2](img/az-blob-adls.png)

## Introduction & Objectives

These notes cover Azure Storage fundamentals, security and access control, and a full end-to-end data pipeline -- from a live OLTP source system through Bronze, Silver, and Gold layers -- implemented with Azure Data Factory. The reference scenario used throughout is a fictional insurance company, chosen because it maps cleanly onto common real-world data engineering patterns.

The following areas are covered, each detailed in the sections below:

- Azure Storage services and account configuration
- Blob Storage vs. Azure Data Lake Storage (ADLS) Gen2 -- concepts and hands-on comparison
- Security: Access Keys, Azure Key Vault, Shared Access Signatures, IAM, Networking, Encryption
- Azure Events (Event Grid) for event-driven architecture
- End-to-end project architecture: OLTP -> Bronze -> Silver -> Gold
- Azure Data Factory: Linked Services, Self-hosted Integration Runtime, Copy pipelines
- Metadata-driven ingestion using a control table, Lookup, and ForEach
- Error handling, fault tolerance, checkpointing, and merge/upsert patterns
- A demo application simulating a live insurance OLTP system

## Azure Storage Fundamentals

Azure Storage can be understood in two separate categories: the storage SERVICE (what kind of data you are storing) and the storage ACCOUNT CONFIGURATION (how that storage behaves).

### Storage Services

| Service | Real-Time Use Case | Key Advantage | Key Limitation |
|---|---|---|---|
| Blob Storage | Claim documents, images, backups, static files | Cheapest, most scalable | No true folder hierarchy |
| ADLS Gen2 | Analytics data lake (Bronze/Silver/Gold) | Real folders + POSIX ACLs | Slightly more setup |
| Azure Files | Shared network drive for on-prem apps | Works like SMB/NFS share | Costlier than Blob |
| Queue Storage | App-to-app messaging, decoupling | Simple, cheap decoupling | No ordering guarantee |
| Table Storage | Simple key-value metadata | Fast lookups, low cost | No joins / complex queries |

### Storage Account Configuration

| Setting | What It Controls | Notes |
|---|---|---|
| Performance | Standard vs Premium | Standard is general-purpose and supports Blob + Files + Queue + Table in one account |
| Replication | LRS, ZRS, GRS, GZRS | More copies = more durability, more cost |
| Access Tier | Hot, Cool, Cold, Archive | Applies to blob data; Archive is cheapest but slow to retrieve |
| Hierarchical Namespace (HNS) | Enables ADLS Gen2 | Must be set at account creation; cannot be changed later |
| Networking / Security | Who can reach the account | Private endpoints, VNet rules, firewall IP allow-lists |

## Blob Storage vs. ADLS Gen2

Normal Blob Storage uses a FLAT namespace -- folder paths like folder1/folder2/file.csv are just text within the blob's name, not real folder objects. Enabling Hierarchical Namespace (HNS) turns that flat structure into a REAL file system -- this is what converts a Blob account into ADLS Gen2.

### What Hierarchical Namespace Enables

- Real folders -- renaming/moving a folder is an instant metadata operation, not a per-file operation
- POSIX-style permissions -- fine-grained access control at the folder level (Manage ACL)
- Much faster performance for big data engines (Spark, Databricks, Synapse) reading/writing many files

### Behavior Comparison

| Test | Plain Blob Storage | ADLS Gen2 |
|---|---|---|
| Create a real folder | Not possible -- only 'Upload to folder' (a naming trick) | '+ Add Directory' creates a real folder object |
| Rename a folder | No rename option on the folder itself | Right-click folder -> Rename works instantly |
| Per-folder permissions | No 'Manage ACL' option exists | Right-click folder -> Manage ACL (Read/Write/Execute per user) |

### Real-World Pipeline Placement

Source systems (claims, policy, web apps) write raw files into Blob Storage as a landing zone -- cheap, simple, no structure needed. From there, data moves into ADLS Gen2, organized into Bronze / Silver / Gold, because that is where analytics engines (Databricks, Synapse) benefit from real folders and permissions.

### Cost Consideration

- Blob Storage (HNS off) is cheaper -- lower transaction cost
- ADLS Gen2 (HNS on) costs slightly more per transaction due to the extra file-system metadata layer
- Storage price per GB is the same either way -- the difference is in transaction/API costs

**Rule of thumb:** use Blob for simple/cheap storage or landing zones; use ADLS Gen2 only when analytics workloads actually benefit from folders and permissions.

## Security & Access Control

| Feature | Purpose | Real-Time Use Case |
|---|---|---|
| Access Keys | Full master access to the storage account | Backend services and pipelines connecting to storage |
| Networking | Controls WHO can reach the storage account | Restrict access to company VNet / office IP only |
| Shared Access Signature (SAS) | Temporary, scoped access | Mobile app uploading claim photos without holding the master key |
| Encryption | Protects data at rest | Compliance requirement for sensitive claims / PII data |
| Front Door + CDN | Fast global content delivery | Public policy documents or marketing content served worldwide |
| Microsoft Defender for Cloud | Threat detection / monitoring | Alerts on suspicious access patterns or malware in uploads |
| IAM (Access Control) | WHO can do WHAT on a resource | Role-based permissions -- e.g. granting a service 'Secrets User' on Key Vault |

### Storage Account Key vs. Azure Key Vault

These are not competing options -- Key Vault protects the storage key, it does not replace it. Key Vault is a secure, centralized vault for secrets (passwords, keys, connection strings, certificates).

|  | Storage Account Key | Azure Key Vault |
|---|---|---|
| What it is | The actual secret / password to the storage account | A secure vault that stores secrets (including that key) |
| Bad practice | Hardcoded directly in app config or pipeline | N/A |
| Best practice | Should live inside Key Vault, not in code | Central secure storage for all secrets |
| Rotation | Manual -- must update every app using it | Rotate once in Key Vault, every connected service gets the new value |

### Secure Connection Pattern (Implemented Live)

The following chain ensures Azure Data Factory never sees or stores a raw secret:

- 1. Storage account key copied and stored as a Secret inside Azure Key Vault
- 2. Data Factory's System-Assigned Managed Identity enabled (gives ADF its own Azure identity)
- 3. Key Vault IAM: 'Key Vault Secrets User' role assigned to that Managed Identity
- 4. ADF Linked Service (Key Vault) created, authenticated via System-assigned managed identity
- 5. ADF Linked Service (Storage) created, pulling its account key from Key Vault at connection time -- no key typed anywhere

Note: new Key Vaults may default to the Azure RBAC permission model, which does not automatically grant the creator secret-management rights -- the 'Key Vault Secrets Officer' role must be explicitly assigned via IAM before secrets can be created.

## IAM (Identity and Access Management)

IAM answers one core question: "WHO is allowed to do WHAT on this specific resource?" Every Azure resource has its own Access Control (IAM) tab.

### The Three Building Blocks

| Piece | Meaning | Example |
|---|---|---|
| Who (Security Principal) | A person, group, or service needing access | A user, or a service's Managed Identity |
| What (Role) | A predefined bundle of permissions | Reader, Contributor, Key Vault Secrets User |
| Where (Scope) | Which resource(s) it applies to | One storage account, a resource group, or a subscription |

### Common Built-In Roles

- Owner -- full control, including managing who else has access
- Contributor -- can create/edit/delete resources, cannot change permissions
- Reader -- view only
- Resource-specific roles -- e.g. Storage Blob Data Reader, Key Vault Secrets User

Creating a resource does not automatically grant permission to use it. Azure is locked down by default -- every access path must be explicitly granted through a role assignment.

![Data warehouse, data lake and lakehouse](img/az-dw-dl-dlh.png)

![File types and where each is used](img/az-file-types.png)

## Check yourself

Try to answer each question before you open it.

??? What is the difference between Blob storage and ADLS Gen2?
ADLS Gen2 is Blob storage with the hierarchical namespace turned on. That gives real folders, fast folder renames and move operations, and folder-level permissions (ACLs), which analytics engines need. Plain Blob has only flat names that look like folders.
???

??? What is the difference between a data warehouse, a data lake and a lakehouse?
A warehouse holds structured, modelled tables queried with SQL. A lake holds any files cheaply, with no enforced structure. A lakehouse keeps files in a lake but adds table features such as transactions, schema and SQL on top (Delta Lake is an example).
???

??? How do RBAC and ACLs differ on a storage account?
RBAC roles are assigned at subscription, resource group or account level and say what a person can do broadly, for example read all data. ACLs are set on folders and files and give finer control. Azure checks RBAC first and only then ACLs.
???
