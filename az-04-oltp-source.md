---
title: The source database: PostgreSQL and the claims portal
tag: Project
date: 2026-12-07
summary: Install PostgreSQL, load the insurance sample data and run a small portal that creates live claims.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- A Windows or macOS laptop where you can install software
- Lesson 2 understood: the database is the source, files in storage are the target

## The source system

Every pipeline needs a source. Here the source is a small PostgreSQL database called `insurance_oltp`, plus a simple web portal that lets you create customers, policies and claims. OLTP means a live transactional system that changes constantly, unlike a file snapshot.

### Architecture Overview

The project follows a medallion-style architecture, adapted so that Silver and Gold live in a real database rather than a file bucket -- because those layers require SQL logic (joins, deduplication, business rules) that a bucket cannot perform on its own.

| Layer | Where It Lives | What Happens There |
|---|---|---|
| Source (OLTP) | PostgreSQL (local) | Live transactional database -- the 'real' application data, constantly changing |
| Bronze | ADLS Gen2 (bucket/container) | Raw, untouched copy of source tables -- no cleaning |
| Silver | A real database (e.g. Azure SQL) | Cleaned, validated, de-duplicated, correctly typed tables |
| Gold | Same database, reporting schema | Business-ready, aggregated tables -- re-modeled as a star schema for fast reporting |

### OLTP Data Model (PostgreSQL)

Normalized, related tables -- typical OLTP design, avoiding data duplication:

| Table | Purpose | Key Columns |
|---|---|---|
| agents | Insurance agents handling policies/claims | agent_id (PK), agent_name, region |
| customers | Policyholder master data | customer_id (PK), name, dob, city, state |
| policies | The insurance contract | policy_id (PK), customer_id (FK), agent_id (FK), policy_type, premium_amount |
| claims | Claims filed against a policy | claim_id (PK), policy_id (FK), claim_date, claim_amount, claim_status, claim_type |
| payments | Money paid out against a claim | payment_id (PK), claim_id (FK), payment_date, payment_amount |

### Why Silver/Gold Must Be a Database, Not a Bucket

Bronze is a simple raw-dump layer -- a bucket is perfect for that. Silver and Gold need SQL logic: joins, deduplication, calculations, and business rules. Files in a bucket cannot execute that logic efficiently; a query engine (a real database) is required to transform and serve the data properly to end users and BI tools.

## Step 1: Install PostgreSQL

PostgreSQL is installed as a local application on both Windows and macOS. The official download page automatically detects the operating system, or a specific platform page can be used directly.

**Windows download page:** [https://www.postgresql.org/download/windows/](https://www.postgresql.org/download/windows/)

**macOS download page:** [https://www.postgresql.org/download/macosx/](https://www.postgresql.org/download/macosx/)

### 1.1 Windows Installation

1. Go to https://www.postgresql.org/download/windows/
2. Click "Download the installer" -- this links to the EDB-hosted installer page.
3. On the EDB page, choose the latest stable version and the Windows x86-64 platform, then download.
4. Run the downloaded .exe file as Administrator.
5. In the setup wizard, keep the default installation directory unless a specific path is required.
6. When prompted to select components, keep all defaults selected (PostgreSQL Server, pgAdmin 4, Command Line Tools, Stack Builder).
7. Choose a data directory (default is fine for most cases).
8. Set and confirm a password for the postgres superuser -- this password will be needed for every future connection, so record it somewhere safe.
9. Keep the default port: 5432.
10. Keep the default locale.
11. Click through to complete the installation. Stack Builder may open afterward -- it can be closed/skipped unless additional tools are needed.
12. To verify: open "SQL Shell (psql)" from the Start Menu, press Enter through the default prompts (server, database, port, username), then enter the password set above. A postgres=# prompt confirms a working installation.

### 1.2 macOS Installation

There are three common ways to install PostgreSQL on macOS. Any one is sufficient -- the EDB installer most closely mirrors the Windows experience.

Option A: EDB Installer (closest to Windows steps)

1. Go to https://www.postgresql.org/download/macosx/
2. Click the link to the installer certified by EDB.
3. Download the latest version for macOS.
4. Open the downloaded .dmg file, then double-click the installer package inside it.
5. If macOS shows a security warning, go to System Settings -> Privacy & Security and allow the installer to run.
6. Follow the setup wizard: keep default install directory, keep all components selected, set a superuser password, keep the default port 5432, keep the default locale.
7. Complete the installation. Stack Builder may open afterward and can be skipped.
8. To verify: open Terminal and run: psql -U postgres -h localhost, then enter the password set above.

Option B: Postgres.app (simplest, no installer)

**Download:** [https://postgresapp.com/downloads.html](https://postgresapp.com/downloads.html)

- A native macOS app that runs from the menu bar -- opening it starts the server, closing it stops the server.
- Requires dragging the app into the Applications folder and double-clicking to launch, then following the on-screen "Initialize" step.

Option C: Homebrew (command line)

With Homebrew already installed, run in Terminal:

brew install postgresql@16

brew services start postgresql@16

### 1.3 Recommended GUI Client (Optional, Either OS)

A GUI client makes browsing tables and running queries easier than a command-line prompt. Two common options:

**pgAdmin (installed automatically with the EDB installer):** [https://www.pgadmin.org/download/](https://www.pgadmin.org/download/)

**DBeaver (works with PostgreSQL and many other databases):** [https://dbeaver.io/download/](https://dbeaver.io/download/)

## Step 2: Create the database and sample data

Download the setup script, open it in pgAdmin (Query Tool) or DBeaver, and run it. It creates `insurance_oltp` with agents, customers, policies, claims and payments.

[Download insurance_oltp_setup.sql](https://maktratech.com/project/insurance_oltp_setup.sql)

## Step 3: Use the portal

## Simulated OLTP Application: SecureShield Insurance Portal

A small local Flask web application represents an insurance company's front-end system, writing live data into the insurance_oltp PostgreSQL database. It illustrates that OLTP is a constantly changing, live system, in contrast to the static snapshot that Bronze ingestion later captures.

### Features

- Corporate-styled portal (navy/gold branding) with proper forms rather than random auto-generated data
- 'File a New Claim' -- dropdown-driven form: select an existing policy (shows the policyholder's name), claim type, status, amount, and date
- 'New Customer + Policy' -- full onboarding form: customer details, city/state, assigned agent, policy type, premium, and start date
- Live-updating dashboard: row counts per table and a recent-claims table, refreshing automatically

### Typical Usage Sequence

- 1. Note the starting row counts in the portal
- 2. File a new claim and onboard a new customer through the forms -- the counts update immediately
- 3. Run the Bronze ingestion pipeline in Azure Data Factory
- 4. Confirm the newly written rows have landed in the Bronze layer in ADLS Gen2, coming from the application's own writes

## If you forget the PostgreSQL password

### Purpose

This guide explains how to reset the password for the PostgreSQL database user (commonly postgres) on a local Windows machine without reinstalling PostgreSQL. The examples use PostgreSQL 18; adjust the service name and paths if your installed version differs.

### Important safety notes

- Use this procedure only on a computer and PostgreSQL instance you administer.
- Temporarily changing local authentication to trust allows local connections without a password. Keep the database service stopped while editing the configuration, restrict the change to localhost, and restore the original authentication settings immediately afterward.
- Do not leave trust authentication enabled. After resetting the password, verify that password authentication is restored.
- Choose a new, strong password. Do not reuse a password shown in screenshots, logs, or earlier messages.

### Step 1 — Open PowerShell as Administrator

Open Start, search for PowerShell, right-click Windows PowerShell, and select Run as administrator.

List PostgreSQL services:

```text
Get-Service *postgres*
```

Identify the service whose status is Running. In the examples below, the service is postgresql-x64-18. Use your actual service name if it differs.

### Step 2 — Find the PostgreSQL data directory

For the known PostgreSQL 18 installation, the likely data directory is:

```text
C:\Program Files\PostgreSQL\18\data
```

If you are unsure, open Windows Services (services.msc), open the PostgreSQL service properties, and inspect the executable path / service command line for the -D data-directory argument. Do not assume the example path if your installation is different.

### Step 3 — Stop the PostgreSQL service

Replace the service name if yours is different:

```text
Stop-Service postgresql-x64-18
```

Confirm the service is stopped:

```text
Get-Service postgresql-x64-18
```

### Step 4 — Back up pg_hba.conf

Run the following command in elevated PowerShell:

```bash
Copy-Item "C:\Program Files\PostgreSQL\18\data\pg_hba.conf" "C:\Program Files\PostgreSQL\18\data\pg_hba.conf.backup"
```

If the file is in a different data directory, update the path. This backup lets you restore the original settings.

### Step 5 — Temporarily allow password-free access from localhost

Open the configuration file in Notepad (run Notepad as administrator if needed):

```text
notepad "C:\Program Files\PostgreSQL\18\data\pg_hba.conf"
```

Find the existing localhost IPv4 and IPv6 host entries. They commonly look like this:

```text
host    all    all    127.0.0.1/32    scram-sha-256
host    all    all    ::1/128         scram-sha-256
```

Temporarily change only the authentication method at the end of those localhost host lines to trust, preserving the other columns. Do not change remote-network entries or broad rules.

```text
host    all    all    127.0.0.1/32    trust
host    all    all    ::1/128         trust
```

Save the file and close Notepad.

### Step 6 — Start PostgreSQL and connect locally

```text
Start-Service postgresql-x64-18
```

Connect to the default postgres database using psql:

```text
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d postgres -h 127.0.0.1
```

If your executable is installed elsewhere, adjust the path. With the temporary localhost trust rule, psql should connect without asking for the old password.

### Step 7 — Set a new password

At the psql prompt, run the following command. Replace the placeholder with a strong, new password and do not share it in screenshots or chat:

```sql
ALTER USER postgres WITH PASSWORD 'REPLACE_WITH_A_NEW_STRONG_PASSWORD';
```

A successful result is:

```sql
ALTER ROLE
```

Exit psql:

```text
\q
```

### Step 8 — Restore password authentication immediately

Stop PostgreSQL before editing the file again:

```text
Stop-Service postgresql-x64-18
```

Reopen pg_hba.conf and restore the two localhost host entries to their original authentication method (commonly scram-sha-256). If you are unsure what the original contents were, restore the backup from Step 4 instead, after confirming it is the correct backup.

```bash
Copy-Item "C:\Program Files\PostgreSQL\18\data\pg_hba.conf.backup" "C:\Program Files\PostgreSQL\18\data\pg_hba.conf" -Force
```

Note: restoring the whole backup also restores every original pg_hba.conf rule. If you made legitimate configuration changes after taking the backup, edit the file carefully instead of overwriting them.

```text
Start-Service postgresql-x64-18
```

### Step 9 — Verify the new password

Run psql again. This time it should prompt for the new password:

```text
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d postgres -h 127.0.0.1 -W
```

Enter the new password. If you reach the postgres=# prompt, the reset worked.

You can also test in DBeaver using:

- Host: 127.0.0.1
- Port: 5432 (unless your instance uses a different port)
- Database: postgres or your target database, such as insurance_oltp
- Username: postgres
- Password: the new password

### Troubleshooting

**Service name not found:** Run Get-Service *postgres* and use the exact service name shown.

**Could not connect:** Confirm the service is Running, check the port, and verify that the psql command points to the intended PostgreSQL installation.

**Database does not exist:** Connect first to the default database postgres, then switch to the intended database after confirming it exists.

**Password authentication still fails:** Confirm the localhost trust rule was active during the reset, then restore scram-sha-256 and retry with the new password.

**Multiple PostgreSQL versions installed:** Make sure the service, data directory, and psql.exe all belong to the same PostgreSQL version.

### Final checklist

- Confirmed the correct PostgreSQL Windows service and data directory.
- Backed up pg_hba.conf.
- Temporarily changed only localhost authentication rules.
- Reset the postgres password.
- Restored password authentication; no trust rule remains enabled.
- Restarted PostgreSQL and successfully tested the new password.
- Updated any applications or ADF linked services that use the old password.

## Check yourself

Try to answer each question before you open it.

??? What does OLTP mean and how is it different from analytics?
OLTP is the live application database that handles many small reads and writes, so tables are normalised. Analytics systems read large volumes, so they use wide, modelled tables. You copy data out of OLTP so reports do not slow the application.
???

??? Why do pipelines read a copy of the data and not the live application tables heavily?
Reading a production database directly can lock or slow it. Pipelines read through a limited, read-only account and, for large tables, only changed rows.
???
