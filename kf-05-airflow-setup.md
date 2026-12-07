---
title: Airflow lab: start Airflow and meet the ten pipelines
tag: Project
date: 2026-12-07
summary: Download the lab, create your .env, start Docker Compose, log in and look at the warehouse in DBeaver.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Docker Desktop installed and running with at least 4 GB of memory (8 GB is better)
- VS Code and DBeaver installed, from the streaming setup lesson
- Python 3.15 available as `py -3.15`
- If the Kafka lab is running, stop it first: `docker compose stop` in its folder

## What you will build

Ten pipelines for a retail bank, run by Apache Airflow. Files arrive, Airflow loads them into a PostgreSQL warehouse, checks them, cleans them and builds reports. Everything runs in Docker and the data is real: credit bureau, complaints and bank holiday files.

## Download

[Download airflow-banking-lab.zip](https://maktratech.com/project/airflow-banking-lab.zip) (about 4 MB). Extract it and open the folder in VS Code.

## What you need

| Item | Detail |
|---|---|
| Docker Desktop | Running, with **at least 4 GB of memory**, ideally 8 GB |
| Docker Compose | Version 2.14 or newer (Docker Desktop includes it) |
| Free ports | **8082** (Airflow web page) and **5433** (warehouse) |
| VS Code, DBeaver | To read the code and look at the data |

If the Kafka lab is running, it does not clash on ports, but together
they need a lot of memory. Stop the Kafka lab first with
`docker compose stop` in its folder.

## Before you start: create the .env file

The lab needs a small settings file named `.env`. It holds two keys and the login for the Airflow web page. They are for your laptop only, so create your own and do not reuse them anywhere real.

1. Open the downloaded folder in VS Code.
2. Copy the file `.env.example` and name the copy `.env` (same folder).
3. In `.env`, replace each `PASTE_A_NEW_KEY_HERE`. Run this in the VS Code terminal twice and paste one result for `FERNET_KEY` and another for `AIRFLOW__API_AUTH__JWT_SECRET`:

```text
py -3.15 -c "import base64,os;print(base64.urlsafe_b64encode(os.urandom(32)).decode())"
```

4. Replace `choose-a-password` with a password you will remember. The user name stays `airflow`.

> Warning: Never commit a real `.env` file to GitHub or share it.

## Start

Open the folder in VS Code, open a terminal, and run:

```
docker compose up airflow-init
```

First time only. It downloads the images and prepares Airflow. Wait for
`airflow-init-1 exited with code 0`. Then:

```
docker compose up -d
docker compose ps
```

You want these up, and the ones with a health check showing `healthy`:

| Container | What it is |
|---|---|
| `airflow-apiserver` | The web page and the API |
| `airflow-scheduler` | Decides what runs, and runs the tasks |
| `airflow-dag-processor` | Reads the files in `dags/` |
| `airflow-db` | Airflow's own database |
| `bank-dw` | The warehouse, where the data is loaded |

The first start takes 1 to 2 minutes to turn healthy.

| Open | Login |
|---|---|
| **http://localhost:8082** | `airflow` and the password you put in `.env` |

### Look at the data in DBeaver

New connection, PostgreSQL:

| Field | Value |
|---|---|
| Host | `127.0.0.1` |
| Port | **`5433`** |
| Database | `bank_dw` |
| User | `postgres` |
| Password | `postgres` |

Four schemas: `staging` (raw), `curated` (clean), `reports`
(summaries) and `ops` (the pipelines' own log). Pipeline 10 creates one more
table, `curated.fx_rates`, the first time it runs.

---

## The pipelines

All ten start **switched off**. Switch one on with the toggle in the web
page. The next three lessons walk through each one.

| File | DAG | Teaches |
|---|---|---|
| `01_hello_pipeline.py` | `hello_pipeline` | Tasks, order with `>>`, passing a value between tasks, templating |
| `02_bureau_monthly_load.py` | `bureau_monthly_load` | Waiting for a file, branching, loading, a quality gate, cleaning, running safely twice. Trigger it and choose a month |
| `03_crm_complaints_daily.py` | `crm_complaints_daily` | A daily schedule, backfill (one run per past day), upserts |
| `04_card_file_simulator.py` | `card_file_simulator` | Plays the bank: drops a payments file every minute |
| `05_card_payments_pipeline.py` | `card_payments_pipeline` | The main pipeline: every 5 minutes, parallel tasks, a gate, reports |
| `06_reference_bank_holidays.py` | `reference_bank_holidays` | The classic style of Python task, and a simple check |
| `07_business_day_gate.py` | `business_day_gate` | Skipping work on weekends and holidays. Skipped is not failed. Needs 06 run first |
| `08_retries_and_failures.py` | `retries_and_failures` | Retries, trigger rules, what still runs after a failure |
| `09_taskgroups_and_mapping.py` | `taskgroups_and_mapping` | One task copied per file (task mapping), and TaskGroups |
| `10_fx_rates_from_api.py` | `fx_rates_from_api` | Calling a web service, connections, passing values. Needs internet |

To see the card pipeline working, switch on **04**, then **05**, and
watch files appear in `data/landing/cards` and rows appear in
`curated.card_payments`.

### The kinds of task used

| Kind | Where |
|---|---|
| `EmptyOperator` | 01, 02, a marker that does nothing |
| `BashOperator` | 01, 04, 07, 09, runs a shell command |
| `@task` (Python) | most of them, a Python function as a task |
| `PythonOperator` | 06, the older way to write the same thing |
| `BranchPythonOperator` | 02, chooses which path to follow |
| `ShortCircuitOperator` | 07, skips everything after it when its answer is no |
| `FileSensor` | 02, 03, waits for a file to exist |
| `SQLExecuteQueryOperator` | 02, 05, 10, runs SQL, from a `.sql` file or written inline |
| `SQLCheckOperator` | 02, 03, 05, 06, 10, a gate: fails the run if a SQL test is false |
| `HttpOperator` | 10, calls a web service |
| Task mapping, `TaskGroup` | 09, many copies of one task, and tidy groups |

---

## The data

| Folder | What | Notes |
|---|---|---|
| `data/landing/bureau/` | 12 monthly credit bureau files, 202510 to 202609 | About 1% of scores are `NH` or blank, bands are written in mixed case, two months use DD/MM/YYYY dates |
| `data/landing/crm/` | 60 daily complaint files, 2026-09-01 to 2026-10-30 | JSON, with nested notes |
| `data/landing/crm/history/` | One large history file | For a later exercise |
| `data/landing/cards/` | Empty. The simulator fills it | |
| `data/reference/` | Bank holidays CSV, branch targets spreadsheets | The spreadsheets are for a later exercise |

---

## Everyday commands

| Command | What it does |
|---|---|
| `docker compose up -d` | Start everything |
| `docker compose ps` | Check it |
| `docker compose logs airflow-scheduler` | The scheduler's log |
| `docker compose stop` / `start` | Pause and resume, keeping data |
| `docker compose down` | Remove the containers, keep the data |
| `docker compose down -v` | Remove everything including the data. A clean slate |

Edit a file in `dags/` and save: the DAG processor picks up the change
within about 30 seconds. Add a new file to `dags/` and it appears within
about 10 seconds, because this project sets
`AIRFLOW__DAG_PROCESSOR__REFRESH_INTERVAL` to 10 (Airflow's own default
is 300, which means a new file can take 5 minutes). No restart needed.

---

## When something goes wrong

| Problem | Do this |
|---|---|
| The web page does not open | `docker compose ps`. Wait until `airflow-apiserver` says healthy, 1 to 2 minutes the first time |
| A container keeps restarting | Almost always memory. Docker Desktop: Settings > Resources, give it 4 GB or more |
| `airflow-init` warns about memory | Same: raise Docker's memory |
| DAG not in the list | Look at the **Import errors** banner in the web page, or run `docker compose exec airflow-scheduler airflow dags list-import-errors` |
| `port is already allocated` for 8082 or 5433 | Something else uses it. Change the left-hand number in `docker-compose.yml` |
| Tables missing in the warehouse | The init script runs only on the first start. `docker compose down -v` then start again |
| A sensor task keeps waiting, then fails | The file is not in `data/landing`. Check the month or date you chose |
| `The quality gate` task fails | That is the gate working. Open its log, and look at `staging.bureau_scores_raw` |
## Check yourself

Try to answer each question before you open it.

??? What is Airflow and what is it not?
Airflow is an orchestrator: it decides when tasks run, in what order, what happens on failure and keeps a history. It is not where heavy data processing should happen. Tasks call databases, Spark or SQL to do the work.
???

??? What are the parts you started and what does each do?
The API server shows the web page, the scheduler decides and starts tasks, the DAG processor reads the files in dags/, the Airflow database stores state and the warehouse container holds the bank data.
???
