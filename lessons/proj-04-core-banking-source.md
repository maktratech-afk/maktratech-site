---
title: Set up the PostgreSQL source and the Core Banking Simulator
tag: Project
date: 2026-12-07
summary: Build the bank_core database and a simulator that keeps changing it, so your pipelines have something to load.
---

## Purpose

This lesson sets up the bank's source system: a PostgreSQL database called `bank_core` and a small web app, the **Core Banking Simulator**, that keeps changing it. Without a source that changes, there is nothing for the pipelines to load incrementally.

The simulator plays the branch teller, mobile app, card switch and loan desk. It writes live events into `bank_core` through a web page at `http://localhost:5050`. Each event type teaches one data engineering idea.

| Event | Share of events | What it teaches |
|---|---|---|
| Transactions (deposit, withdrawal, card, UPI) | about 78% | Incremental load on `updated_at` |
| Reversals | about 2% | Corrections in Silver |
| Address moves, segment changes | about 3% each | SCD Type 2 |
| New customers, phone/KYC updates, card blocks | 3%, 2%, 1% | Inserts and updates |
| Loan applications, progress, EMI payments | 2%, 3%, 2% | Loan lifecycle facts |

The app also has a branch desk (manual deposit or withdrawal, customer move or segment change) and an end-of-day batch that marks missed instalments overdue.

## Prerequisites

Check all four before running anything.

- PostgreSQL installed and running, and you know the password of the `postgres` user
- Python 3 installed (3.11 was used) and `pip` working
- The `banking_source_data` folder unzipped on your machine
- A Command Prompt (cmd) window open

## Steps

Five steps take you from an empty PostgreSQL server to a running simulator.

1. Open the setup folder. In Command Prompt, go to the PostgreSQL folder inside the source data package:

```bash
cd <your path>\banking_source_data\01_core_banking\postgres
```

2. Install the Python packages:

```bash
pip install -r requirements.txt
```

3. Set the password once for this window. The app reads it from `PG_PASSWORD`, so you do not retype it. Nothing is echoed when you type a password at a prompt, which makes typos easy, so setting it here is safer:

```bash
set PG_PASSWORD=<your postgres password>
```

4. Build the database. The script creates `bank_core`, the tables and the `updated_at` triggers, then loads the data (about 1 million transaction rows, so allow a few minutes). If it asks for the password, type it:

```bash
python setup_postgres.py
```

5. Start the simulator, then open `http://localhost:5050` in your browser:

```bash
python bank_app.py
```

## Verify

The setup worked if the page opens and the top tiles show about **20,000 customers** and **35,000 accounts**.

1. Check the tiles: Customers, Accounts, Transactions today, Value today, Open loan applications, Latest change.
2. Under **Simulator**, type `100` in **Run a batch now** and click **Run events**.
3. Watch **Transactions today** rise, and new lines appear in the Activity log and Latest transactions.
4. Optional: click **Start auto mode** to generate about 60 events per minute while you build pipelines. Click **Stop auto mode** when you are done.

> Tip: Watch the numbers change before you touch Fabric. That change is exactly what the pipelines will load.

## Troubleshooting

Both errors below appeared in the lab, and each has a different cause.

| Error in the terminal | Meaning | Fix |
|---|---|---|
| `database "bank_core" does not exist` | PostgreSQL accepted the password, but the database was never created or was dropped. | Run `python setup_postgres.py`, then start the app again. |
| `password authentication failed for user "postgres"` | The password given to the app is wrong. A typo is the usual cause, and the app keeps the wrong password until it restarts. | Press Ctrl+C, run `set PG_PASSWORD=<correct password>`, then start the app again. |

To test a password on its own before starting the app, run this and look for `Password OK`:

```bash
python -c "import psycopg2; psycopg2.connect(host='127.0.0.1', user='postgres', dbname='postgres', password='<password>'); print('Password OK')"
```

If you forgot the password, reset it for the `postgres` user in PostgreSQL before continuing.

> Interview: "How did you create a realistic source for incremental loads?" I built a small app that writes live inserts and updates into PostgreSQL. A trigger refreshes `updated_at` on every change, which gives the pipeline a watermark column to filter on.
