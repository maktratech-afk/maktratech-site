---
title: Airflow 2: schedules, backfill, near real time and skipping
tag: Project
date: 2026-12-07
summary: A daily schedule with backfill, a file simulator with a five-minute pipeline, and a business-day gate.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson "Airflow lab: start Airflow" done and `docker compose ps` shows all five containers healthy
- You can log in at http://localhost:8082
- DBeaver connected to `bank_dw` on port 5433
- Lesson "Airflow 1" done, including the bank holidays pipeline `06` (pipeline 07 needs its table)

### 4. `03_crm_complaints_daily.py` : a schedule and a backfill

**You learn:** `@daily`, `catchup`, one run per day, upsert.

> Note: This one runs on a schedule, once a day. I switch it on and Airflow notices ten past days it never ran, and runs all ten. That is a backfill.

**Do this:** switch it on. Watch ten runs appear in the **Grid**, one column each. Click a run and show its date. In DBeaver: `SELECT COUNT(*) FROM curated.crm_complaints;`

> Note: Each run read its own day's file. `{{ ds_nodash }}` is that day's date.

**Try this:** raise `end_date` in the file and watch more days load.

**The code of 03_crm_complaints_daily.py**

Open `dags/03_crm_complaints_daily.py` in VS Code. This is the whole file:

```python
"""
03_crm_complaints_daily.py : load one day of CRM complaints, once a day.

This one runs on a SCHEDULE. Each run is for one day and loads that
day's file, crm_complaints_YYYYMMDD.json.

Switch it on and Airflow runs it once for EVERY day from the start date
up to the end date: this is called a backfill (or "catchup"). Ten days
means ten runs, each with its own date. To load more days, change
end_date below (files exist up to 2026-10-30).
"""

import json                                                     # reads the JSON file
import os                                                       # checks a file exists
import re                                                       # tidies category names
from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, task, get_current_context          # pipeline and python tasks
from airflow.providers.postgres.hooks.postgres import PostgresHook          # talks to PostgreSQL
from airflow.providers.standard.sensors.filesystem import FileSensor        # waits for a file
from airflow.providers.common.sql.operators.sql import SQLCheckOperator     # checks a SQL result

DATA = "/opt/airflow/data"                                      # the data folder inside the container
WAREHOUSE = "bank_dw"                                           # the saved database connection

def tidy(text):
    """'DIGITAL_BANKING', 'digital banking' and 'Digital Banking' all become 'Digital Banking'."""
    if not text:
        return text
    return " ".join(w.capitalize() for w in re.split(r"[\s_]+", text.strip()))

with DAG(
    dag_id="crm_complaints_daily",
    description="Load one day of complaints from the CRM JSON file",
    start_date=datetime(2026, 9, 1),                            # the first day to run for
    end_date=datetime(2026, 9, 10),                             # the last day (raise it to load more)
    schedule="@daily",                                          # once a day, at midnight UTC
    catchup=True,                                               # run for every past day too
    max_active_runs=2,                                          # at most 2 days at the same time
    template_searchpath=["/opt/airflow/sql"],
    default_args={"retries": 1, "retry_delay": timedelta(seconds=10)},
    tags=["lesson", "files", "crm", "scheduled"],
):
    # WAIT for that day's file. {{ ds_nodash }} is the run's date as 20260901.
    wait_for_file = FileSensor(
        task_id="wait_for_file",
        filepath=DATA + "/landing/crm/crm_complaints_{{ ds_nodash }}.json",
        fs_conn_id="fs_default",
        poke_interval=5,
        timeout=60,
        mode="poke",
    )

    @task
    def load_complaints():
        """Read the JSON file and save every complaint and every note."""
        day = get_current_context()["ds_nodash"]                # this run's date, e.g. 20260901
        file_name = f"crm_complaints_{day}.json"
        path = f"{DATA}/landing/crm/{file_name}"
        if not os.path.isfile(path):
            raise FileNotFoundError(path)
        with open(path, encoding="utf-8") as f:
            complaints = json.load(f)                           # a list of complaints

        complaint_rows, note_rows = [], []
        for c in complaints:
            res = c.get("resolution") or {}                     # resolution can be missing (null)
            complaint_rows.append((
                c["complaint_id"], (c.get("customer_ref") or None), c["opened_at"], c.get("channel"),
                tidy(c.get("category")), tidy(c.get("sub_category")), tidy(c.get("priority")),
                tidy(c.get("status")), c.get("assigned_team"), c.get("resolved_at"),
                res.get("code"), res.get("compensation_inr"), file_name))
            for seq, n in enumerate(c.get("notes") or [], start=1):     # each complaint has several notes
                note_rows.append((c["complaint_id"], seq, n.get("note_ts"), n.get("author"), n.get("text")))

        conn = PostgresHook(postgres_conn_id=WAREHOUSE).get_conn()
        try:
            with conn.cursor() as cur:
                # UPSERT: insert, or update if the complaint was already there.
                # This is what makes a re-run safe.
                cur.executemany(
                    "INSERT INTO curated.crm_complaints (complaint_id, customer_ref, opened_at, channel, "
                    "category, sub_category, priority, status, assigned_team, resolved_at, resolution_code, "
                    "compensation_inr, source_file) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) "
                    "ON CONFLICT (complaint_id) DO UPDATE SET status = EXCLUDED.status, "
                    "resolved_at = EXCLUDED.resolved_at, resolution_code = EXCLUDED.resolution_code, "
                    "compensation_inr = EXCLUDED.compensation_inr, source_file = EXCLUDED.source_file, "
                    "loaded_at = now()", complaint_rows)
                cur.executemany(
                    "INSERT INTO curated.crm_complaint_notes (complaint_id, note_seq, note_ts, author, note_text) "
                    "VALUES (%s,%s,%s,%s,%s) ON CONFLICT (complaint_id, note_seq) DO NOTHING", note_rows)
                cur.execute(
                    "INSERT INTO ops.file_log (source_system, file_name, rows_loaded) VALUES ('crm', %s, %s) "
                    "ON CONFLICT (source_system, file_name) DO UPDATE SET rows_loaded = EXCLUDED.rows_loaded, "
                    "loaded_at = now()", (file_name, len(complaint_rows)))
            conn.commit()
        finally:
            conn.close()
        print(f"{file_name}: {len(complaint_rows)} complaints, {len(note_rows)} notes")
        return len(complaint_rows)

    # CHECK that the file produced rows. Fails the run if it did not.
    check_loaded = SQLCheckOperator(
        task_id="check_loaded", conn_id=WAREHOUSE, sql="crm_loaded_check.sql")

    wait_for_file >> load_complaints() >> check_loaded
```

### 5. `04_card_file_simulator.py` and `05_card_payments_pipeline.py` : near real time

**You learn:** cron schedules, files arriving, parallel tasks, gates, safe re-runs.

> Note: 04 plays the bank's card system and drops a new file every minute. 05 runs every five minutes and picks up whatever is new.

**Do this:** switch on 04. In VS Code watch `data/landing/cards` fill up. Then switch on 05. After a run, in DBeaver:

```sql
SELECT COUNT(*) FROM curated.card_payments;
SELECT * FROM reports.card_hourly_summary ORDER BY hour_start, channel;
SELECT * FROM reports.fraud_suspects;
```

In the Graph of 05 point out `hourly_summary` and `fraud_suspects` sitting side by side. "Neither needs the other, so they run together."

> Note: Open the last task's log. That is the report.

**The code of 04_card_file_simulator.py**

Open `dags/04_card_file_simulator.py` in VS Code. This is the whole file:

```python
"""
04_card_file_simulator.py : plays the bank's card system.

In real life, a source system drops a file of recent payments every few
minutes. This DAG does that, so the pipeline in file 05 has something
arriving all the time. It runs every minute and writes one CSV file
into data/landing/cards.

Switch this on, then switch on 05. You can watch the files appear in
the data/landing/cards folder in VS Code.
"""

from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, task, get_current_context          # pipeline and python tasks
from airflow.providers.standard.operators.bash import BashOperator   # runs a shell command

import payments                                                 # our payment generator, in the include folder

CARD_DIR = "/opt/airflow/data/landing/cards"                    # where the files are dropped

with DAG(
    dag_id="card_file_simulator",
    description="Drops a new card payments file every minute",
    start_date=datetime(2026, 1, 1),
    schedule="* * * * *",                                       # cron: every minute
    catchup=False,                                              # do not make files for the past
    max_active_runs=1,                                          # one run at a time
    tags=["lesson", "simulator", "cards"],
):
    @task
    def drop_payment_file():
        """Make about 100 payments and write them to a new file."""
        ctx = get_current_context()
        stamp = ctx["ts_nodash"]                                # this run's time, like 20261206T051500
        seed = int(stamp.replace("T", "")[-10:])                # a different seed each minute
        rows = payments.make_batch(seed=seed)                   # the payments
        path = f"{CARD_DIR}/card_auth_{stamp}.csv"
        payments.write_csv(path, rows)                          # write the file
        print(f"wrote {len(rows)} payments to {path}")
        return path

    # Tidy up: delete files older than 2 hours, so the folder does not grow forever.
    # The log table remembers every file that was loaded, so this loses nothing.
    tidy_old_files = BashOperator(
        task_id="tidy_old_files",
        bash_command=f"find {CARD_DIR} -name 'card_auth_*.csv' -mmin +120 -delete; echo tidied",
    )

    drop_payment_file() >> tidy_old_files
```

**The code of 05_card_payments_pipeline.py**

Open `dags/05_card_payments_pipeline.py` in VS Code. This is the whole file:

```python
"""
05_card_payments_pipeline.py : the main pipeline. Runs every 5 minutes.

  find new files  ->  load them  ->  quality gate  ->  +-- hourly summary --+--> report
                                                       +-- fraud suspects --+

The two steps in the middle run at the same time, because neither needs
the other. Everything is safe to run twice: a file is loaded once, and
each report is rebuilt rather than added to.
"""

import csv                                                      # reads the CSV files
import glob                                                     # lists the files in a folder
import os                                                       # file names
from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, task                               # pipeline and python tasks
from airflow.providers.postgres.hooks.postgres import PostgresHook          # talks to PostgreSQL
from airflow.providers.common.sql.operators.sql import (                    # tasks that run SQL
    SQLCheckOperator, SQLExecuteQueryOperator)

CARD_DIR = "/opt/airflow/data/landing/cards"                    # where the simulator drops files
WAREHOUSE = "bank_dw"                                           # the saved database connection

with DAG(
    dag_id="card_payments_pipeline",
    description="Every 5 minutes: load new payment files, build the hourly summary and the fraud list",
    start_date=datetime(2026, 1, 1),
    schedule="*/5 * * * *",                                     # cron: every 5 minutes
    catchup=False,
    max_active_runs=1,                                          # never two runs at once
    template_searchpath=["/opt/airflow/sql"],
    default_args={"retries": 2, "retry_delay": timedelta(seconds=20)},
    tags=["lesson", "cards", "pipeline"],
):
    @task
    def find_new_files():
        """List the files in the landing folder that are not in the log yet."""
        on_disk = sorted(os.path.basename(p) for p in glob.glob(f"{CARD_DIR}/card_auth_*.csv"))
        hook = PostgresHook(postgres_conn_id=WAREHOUSE)
        done = {r[0] for r in hook.get_records(               # the files already loaded
            "SELECT file_name FROM ops.file_log WHERE source_system = 'cards'")}
        new = [f for f in on_disk if f not in done]
        print(f"{len(on_disk)} files on disk, {len(done)} already loaded, {len(new)} new")
        return new                                              # passed to the next task

    @task
    def load_new_files(files):
        """Load every new file into curated.card_payments, then log it."""
        hook = PostgresHook(postgres_conn_id=WAREHOUSE)
        conn = hook.get_conn()
        total = 0
        try:
            with conn.cursor() as cur:
                for name in files:                              # one file at a time
                    with open(f"{CARD_DIR}/{name}", newline="", encoding="utf-8") as f:
                        rows = [(r["auth_id"], r["event_ts"], int(r["card_id"]), r["card_last4"],
                                 r["card_network"], int(r["merchant_id"]), r["merchant_name"],
                                 r["merchant_category"], r["merchant_country"], r["currency"],
                                 float(r["amount"]), r["channel"], r["entry_mode"],
                                 r["response_code"], r["response_desc"], name)
                                for r in csv.DictReader(f)]
                    cur.executemany(                            # ON CONFLICT: a repeated payment is skipped
                        "INSERT INTO curated.card_payments (auth_id, event_ts, card_id, card_last4, "
                        "card_network, merchant_id, merchant_name, merchant_category, merchant_country, "
                        "currency, amount, channel, entry_mode, response_code, response_desc, source_file) "
                        "VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) "
                        "ON CONFLICT (auth_id) DO NOTHING", rows)
                    cur.execute(                                # remember the file
                        "INSERT INTO ops.file_log (source_system, file_name, rows_loaded) "
                        "VALUES ('cards', %s, %s) ON CONFLICT DO NOTHING", (name, len(rows)))
                    total += len(rows)
            conn.commit()                                       # save everything together
        finally:
            conn.close()
        print(f"loaded {total} payments from {len(files)} files")
        return total

    # GATE: stop if the payments table looks wrong.
    quality_gate = SQLCheckOperator(
        task_id="quality_gate", conn_id=WAREHOUSE, sql="card_quality_gate.sql")

    # These two read the same table and write to different ones, so they run side by side.
    hourly_summary = SQLExecuteQueryOperator(
        task_id="hourly_summary", conn_id=WAREHOUSE, sql="card_hourly_summary.sql")
    fraud_suspects = SQLExecuteQueryOperator(
        task_id="fraud_suspects", conn_id=WAREHOUSE, sql="card_fraud_suspects.sql")

    @task
    def print_report():
        """Print a short report. It appears in this task's log in the web page."""
        hook = PostgresHook(postgres_conn_id=WAREHOUSE)
        total = hook.get_first("SELECT COUNT(*) FROM curated.card_payments")[0]
        last5 = hook.get_first("SELECT COUNT(*) FROM curated.card_payments "
                               "WHERE event_ts >= now() - INTERVAL '5 minutes'")[0]
        print(f"payments stored: {total:,}   in the last 5 minutes: {last5:,}")
        print("fraud suspects this hour:")
        for card, rule, detail in hook.get_records(
                "SELECT card_id, rule, detail FROM reports.fraud_suspects "
                "WHERE detected_hour = date_trunc('hour', now()) ORDER BY detected_at DESC LIMIT 10"):
            print(f"   card {card}  {rule:18s} {detail}")

    # The order.
    new_files = find_new_files()
    loaded = load_new_files(new_files)                          # receives the list from find_new_files
    loaded >> quality_gate >> [hourly_summary, fraud_suspects] >> print_report()
```

### 6. `07_business_day_gate.py` : skip is not fail

**You learn:** `ShortCircuitOperator`, skipped tasks, a business rule.

> Note: The bank must not settle on a holiday. The first task asks whether today is a business day. If not, everything after it is skipped. Skipped is pink. It is not an error.

**Do this:** trigger with `2026-01-26` (a holiday), `2026-01-31` (a Saturday) and `2026-02-02` (a Monday). The first two skip, the third runs. Read the first task's log each time.

**The code of 07_business_day_gate.py**

Open `dags/07_business_day_gate.py` in VS Code. This is the whole file:

```python
"""
07_business_day_gate.py : skip a job on weekends and bank holidays.

A real rule in banking: settlement and similar jobs must not run when the
bank is closed. The first task asks "is today a business day?". If the
answer is no, every task after it is SKIPPED (shown in pink in the web
page). Skipped is not the same as failed.

It reads the holidays loaded by 06_reference_bank_holidays, so run that
one first. Trigger this DAG and type a date to test it:
    2026-01-26   Republic Day   -> skipped
    2026-01-31   a Saturday     -> skipped
    2026-02-02   a Monday       -> runs
Leave the date empty to use today.
"""

from datetime import date, datetime                            # dates

from airflow.sdk import DAG, Param, task, get_current_context   # pipeline, parameters, python tasks
from airflow.providers.postgres.hooks.postgres import PostgresHook          # talks to PostgreSQL
from airflow.providers.standard.operators.bash import BashOperator          # runs a shell command
from airflow.providers.standard.operators.python import ShortCircuitOperator  # stops everything after it, if False

WAREHOUSE = "bank_dw"                                           # the saved database connection

def is_business_day():
    """Return True if the bank is open on the chosen date, otherwise False."""
    text = get_current_context()["params"]["run_date"]          # what was typed in the Trigger form
    day = date.fromisoformat(text) if text else date.today()    # empty means today
    if day.weekday() >= 5:                                      # Monday is 0, so 5 and 6 are Saturday and Sunday
        print(f"{day} is a weekend: the bank is closed")
        return False
    row = PostgresHook(postgres_conn_id=WAREHOUSE).get_first(   # look the date up in the holidays table
        "SELECT holiday_name FROM curated.bank_holidays WHERE holiday_date = %s", parameters=(day,))
    if row:
        print(f"{day} is a bank holiday ({row[0]}): the bank is closed")
        return False
    print(f"{day} is a business day: carry on")
    return True

with DAG(
    dag_id="business_day_gate",
    description="Runs the settlement steps only when the bank is open",
    start_date=datetime(2026, 1, 1),
    schedule=None,                                              # run by hand, so you can try different dates
    catchup=False,
    params={"run_date": Param("", type="string", description="A date like 2026-01-26. Empty means today")},
    tags=["lesson", "gate", "skip"],
):
    # The gate. True: carry on. False: skip everything after this task.
    gate = ShortCircuitOperator(task_id="is_business_day", python_callable=is_business_day)

    # Pretend jobs that must only run on a business day.
    run_settlement = BashOperator(task_id="run_settlement", bash_command='echo "settling the day\'s payments"')

    @task
    def send_report():
        print("settlement report sent")

    gate >> run_settlement >> send_report()
```

## Check yourself

Try to answer each question before you open it.

??? What is a backfill and what does catchup do?
Backfill runs a schedule for past days it never ran. With catchup on, switching the pipeline on creates one run per missed day, each reading its own day's file.
???

??? Why can two report tasks run in parallel?
Neither needs the other's output, so Airflow starts them together. You show that by drawing no arrow between them.
???

??? Is a skipped task a failed task?
No. A skip is a decision, for example no settlement on a holiday. It shows pink, not red.
???
