---
title: Airflow 3: retries, failures, mapping and web services
tag: Project
date: 2026-12-07
summary: Retries and trigger rules, one task copied per file, TaskGroups and a call to a web service.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson "Airflow lab: start Airflow" done and `docker compose ps` shows all five containers healthy
- You can log in at http://localhost:8082
- DBeaver connected to `bank_dw` on port 5433
- Lessons "Airflow 1" and "Airflow 2" done
- Internet access from your laptop (pipeline 10 calls a web service)

### 7. `08_retries_and_failures.py` : when things go wrong

**You learn:** `retries`, `retry_delay`, trigger rules, why a run's colour is decided by its last tasks.

> Note: Outside services fail. The call here fails twice on purpose. Watch the task go yellow while it waits to retry, then green.

**Do this:** trigger it normally. Open **Logs** and find attempts 1, 2 and 3.

**Then:** trigger with `fail_always` ticked. Four attempts, then red. Point at what still ran: the alert, because its rule is "run if something failed", and the cleanup, because its rule is "run always".

> Note: Why is the run red and not green? Because of `publish_result`. Airflow judges a run by its last tasks. Without that task the alert and the cleanup would turn the run green after a failure.

**The code of 08_retries_and_failures.py**

Open `dags/08_retries_and_failures.py` in VS Code. This is the whole file:

```python
"""
08_retries_and_failures.py : what happens when something goes wrong.

Outside services fail now and then. Airflow's answer is to try again, and
to let you decide what runs after a failure.

The first task pretends to call a partner's service. It FAILS on the first
two attempts and works on the third. Watch it in the web page: it turns
yellow (waiting to retry) twice, then green.

Trigger it twice:
  1. As it is. The task retries and the run ends green.
  2. With fail_always ticked. The task fails on every attempt, and you
     can see exactly which tasks still run: the ones with a rule that
     says "run even after a failure".
"""

from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, Param, task, get_current_context   # pipeline, parameters, python tasks

with DAG(
    dag_id="retries_and_failures",
    description="A flaky task that retries, and tasks that react to failure",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
    params={"fail_always": Param(False, type="boolean",
                                 description="Tick it to make the partner call fail every time")},
    tags=["lesson", "retries", "failure"],
):
    # retries=3: after a failure, try again up to 3 more times.
    # retry_delay: wait 5 seconds between attempts.
    @task(retries=3, retry_delay=timedelta(seconds=5))
    def call_partner_service():
        ctx = get_current_context()
        attempt = ctx["ti"].try_number                          # 1 on the first try, 2 on the second...
        print(f"calling the partner service, attempt {attempt}")
        if ctx["params"]["fail_always"] or attempt < 3:         # fail until the third attempt
            raise RuntimeError(f"partner service unavailable (attempt {attempt})")
        print("the partner service answered")
        return {"payments": 120}

    # Runs only if the call above succeeded. This is the default rule: all_success.
    @task
    def process_answer(answer):
        print(f"processing {answer['payments']} payments")

    # trigger_rule="one_failed": runs only when something before it failed.
    @task(trigger_rule="one_failed")
    def alert_the_team():
        print("ALERT: the pipeline failed. Someone needs to look at it.")

    # trigger_rule="all_done": runs always, whether the earlier tasks passed or failed.
    @task(trigger_rule="all_done")
    def clean_up():
        print("cleaning up temporary files (runs whatever happened)")

    # The last task of the real work. It uses the default rule (all_success).
    #
    # WHY IT IS HERE: Airflow decides whether a whole RUN passed or failed by
    # looking at the LAST tasks in the graph. alert_the_team and clean_up
    # succeed even after a failure, so without this task the run would show
    # green although the partner call failed. This task fails with it, so
    # the run is correctly shown as failed.
    @task
    def publish_result():
        print("result published")

    answer = call_partner_service()
    processed = process_answer(answer)
    processed >> publish_result()
    processed >> clean_up()
    [answer, processed] >> alert_the_team()
```

### 8. `09_taskgroups_and_mapping.py` : many files at once

**You learn:** dynamic task mapping, TaskGroups.

> Note: I wrote one task. Airflow made twelve copies, one per file, and ran them side by side. If tomorrow there are thirteen files, nobody edits anything.

**Do this:** trigger it. In the Graph, fold and unfold the two groups. Click the mapped task and show the count. Read `print_table`'s log.

> Note: Groups change nothing about how it runs. They only keep the picture tidy.

**The code of 09_taskgroups_and_mapping.py**

Open `dags/09_taskgroups_and_mapping.py` in VS Code. This is the whole file:

```python
"""
09_taskgroups_and_mapping.py : two ways to handle many things at once.

THE JOB: look at all 12 monthly credit bureau files and report how many
rows each has and how many credit scores are missing.

TASK MAPPING: write ONE task, and Airflow makes one copy for every file.
Twelve files means twelve copies, running side by side. If the number of
files changes tomorrow, the pipeline needs no edit. In the web page the
mapped task shows a count, and you can click into each copy.

TASK GROUPS: purely to keep the graph tidy. A group is a labelled box
around related tasks that you can fold and unfold. It changes nothing
about how the tasks run.

Nothing is written to the database. It only reads files, so it is safe to
run as often as you like.
"""

import csv                                                      # reads the CSV files
import glob                                                     # lists the files in a folder
import os                                                       # file names
import statistics                                               # the median
from datetime import datetime                                   # dates

from airflow.sdk import DAG, TaskGroup, task                    # pipeline, group, python tasks
from airflow.providers.standard.operators.bash import BashOperator   # runs a shell command

BUREAU_DIR = "/opt/airflow/data/landing/bureau"                 # where the monthly files are

with DAG(
    dag_id="taskgroups_and_mapping",
    description="Profile every bureau file in parallel, then report",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
    tags=["lesson", "mapping", "taskgroup"],
):
    # ---- the tasks, defined first ------------------------------------
    @task
    def list_files():
        """Return the list of bureau files. The mapped task below is copied once per item."""
        files = sorted(glob.glob(f"{BUREAU_DIR}/bureau_scores_*.csv"))
        print(f"found {len(files)} files")
        return files

    # ONE definition. Calling it with .expand(path=...) makes one copy per file.
    @task
    def profile_file(path):
        """Count the rows and the missing scores in ONE file."""
        rows = missing = 0
        with open(path, newline="", encoding="utf-8") as f:
            for r in csv.DictReader(f):
                rows += 1
                if not (r["credit_score"] or "").strip().isdigit():   # blank, or 'NH' for no history
                    missing += 1
        result = {"file": os.path.basename(path), "rows": rows, "missing": missing,
                  "missing_pct": round(100.0 * missing / rows, 2)}
        print(result)
        return result                                           # all twelve results are collected into a list

    @task
    def print_table(profiles):
        """Print one line per file."""
        print(f"{'file':28s}{'rows':>8s}{'missing':>9s}{'missing %':>11s}")
        for p in sorted(profiles, key=lambda x: x["file"]):
            print(f"{p['file']:28s}{p['rows']:>8,}{p['missing']:>9,}{p['missing_pct']:>10.2f}%")
        print(f"{len(profiles)} files, {sum(p['rows'] for p in profiles):,} rows in total")

    @task
    def flag_outliers(profiles):
        """Flag any month whose missing share is well above the usual."""
        usual = statistics.median(p["missing_pct"] for p in profiles)
        limit = round(usual * 1.15, 2)                          # 15% above the median
        odd = [p for p in profiles if p["missing_pct"] > limit]
        print(f"usual missing share {usual}%, flag above {limit}%")
        for p in odd:
            print(f"   CHECK {p['file']}: {p['missing_pct']}% missing")
        if not odd:
            print("   nothing unusual")

    # ---- GROUP 1: get ready ------------------------------------------
    with TaskGroup(group_id="prepare"):
        check_folder = BashOperator(                            # fails if the folder is missing
            task_id="check_folder", bash_command=f"test -d {BUREAU_DIR} && echo folder found")
        files = list_files()
        check_folder >> files

    # ---- the mapped step: twelve copies, side by side ----------------
    profiles = profile_file.expand(path=files)

    # ---- GROUP 2: report, two tasks side by side ---------------------
    with TaskGroup(group_id="report"):
        print_table(profiles)
        flag_outliers(profiles)
```

### 9. `10_fx_rates_from_api.py` : calling a web service

**You learn:** `HttpOperator`, connections, passing a value between tasks, upsert.

> Note: Not every source is a file. Here we call a web service. The address is not in the code. It is a saved connection called `fx_api`, so the code never changes when the address does.

**Do this:** trigger it. Open the log of `get_rates` and find the answer. In DBeaver: `SELECT * FROM curated.fx_rates;`

> Note: On a weekend the date is Friday's. The bank that publishes the rates does not publish on weekends. That is correct, not a bug.

Needs internet from the laptop.

**The code of 10_fx_rates_from_api.py**

Open `dags/10_fx_rates_from_api.py` in VS Code. This is the whole file:

```python
"""
10_fx_rates_from_api.py : fetch exchange rates from a web service.

Not every source is a file. Often it is a web service that you call over
HTTP. This pipeline calls the free Frankfurter API (European Central Bank
reference rates, no sign-up, no key) and stores the rates:

  create the table  ->  call the API  ->  save the rates  ->  check them

The address of the service is NOT in this file. It lives in a saved
connection called fx_api, set in docker-compose.yml, the same way the
database address does. Change the connection and the code does not change.

Rates are published on ECB working days. On a weekend the API simply
returns the last working day's rates, so the stored date can be earlier
than today. That is correct behaviour, not an error.

This one needs internet access from your laptop.
"""

from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, task                               # pipeline and python tasks
from airflow.providers.postgres.hooks.postgres import PostgresHook          # talks to PostgreSQL
from airflow.providers.http.operators.http import HttpOperator              # calls a web service
from airflow.providers.common.sql.operators.sql import (                    # tasks that run SQL
    SQLCheckOperator, SQLExecuteQueryOperator)

WAREHOUSE = "bank_dw"                                           # the database connection
CURRENCIES = "USD,EUR,GBP,JPY,SGD,HKD,THB,AUD,CAD,CHF"          # the 10 currencies we want, against the rupee

with DAG(
    dag_id="fx_rates_from_api",
    description="Call the Frankfurter API and store today's INR exchange rates",
    start_date=datetime(2026, 1, 1),
    schedule="0 9 * * 1-5",                                     # cron: 09:00 on weekdays (1-5 = Monday to Friday)
    catchup=False,
    default_args={"retries": 2, "retry_delay": timedelta(seconds=20)},   # networks are flaky: try again
    tags=["lesson", "api", "http"],
):
    # 1. Make sure the table exists. The SQL is written right here instead of in a .sql file.
    create_table = SQLExecuteQueryOperator(
        task_id="create_table",
        conn_id=WAREHOUSE,
        sql="""
            CREATE TABLE IF NOT EXISTS curated.fx_rates (
                rate_date      DATE          NOT NULL,
                base_currency  TEXT          NOT NULL,
                quote_currency TEXT          NOT NULL,
                rate           NUMERIC(18,8) NOT NULL,
                loaded_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
                PRIMARY KEY (rate_date, base_currency, quote_currency)
            )""",
    )

    # 2. Call the API. This is a GET to  <connection address>/v1/latest?base=INR&symbols=...
    #    response_filter decides what is kept: here the JSON answer, which is passed
    #    to the next task (Airflow calls this passing of values an XCom).
    get_rates = HttpOperator(
        task_id="get_rates",
        http_conn_id="fx_api",                                  # the saved connection: where the service is
        endpoint="v1/latest",                                   # the path on that service
        method="GET",
        data={"base": "INR", "symbols": CURRENCIES},            # for a GET these become ?base=INR&symbols=...
        response_filter=lambda response: response.json(),       # keep the JSON, not the raw text
        log_response=True,                                      # also show the answer in the task log
    )

    # 3. Save the rates. The API answers like:
    #    {"amount": 1.0, "base": "INR", "date": "2026-10-30", "rates": {"USD": 0.0119, ...}}
    @task
    def save_rates(answer):
        rows = [(answer["date"], answer["base"], currency, rate)
                for currency, rate in answer["rates"].items()]  # one row per currency
        conn = PostgresHook(postgres_conn_id=WAREHOUSE).get_conn()
        try:
            with conn.cursor() as cur:
                cur.executemany(                                # upsert: running it twice does no harm
                    "INSERT INTO curated.fx_rates (rate_date, base_currency, quote_currency, rate) "
                    "VALUES (%s, %s, %s, %s) ON CONFLICT (rate_date, base_currency, quote_currency) "
                    "DO UPDATE SET rate = EXCLUDED.rate, loaded_at = now()", rows)
            conn.commit()
        finally:
            conn.close()
        print(f"saved {len(rows)} rates for {answer['date']}")
        return answer["date"]

    # 4. A gate: the latest date must have all 10 currencies.
    check_rates = SQLCheckOperator(
        task_id="check_rates",
        conn_id=WAREHOUSE,
        sql="SELECT COUNT(*) >= 10 FROM curated.fx_rates "
            "WHERE rate_date = (SELECT MAX(rate_date) FROM curated.fx_rates)",
    )

    create_table >> get_rates
    save_rates(get_rates.output) >> check_rates                 # .output is what get_rates returned
```

## The kinds of task you have now used

| Kind | Used in |
|---|---|
| `EmptyOperator` | 01, 02 |
| `BashOperator` | 01, 04, 07, 09 |
| `@task` / `PythonOperator` | most of them, and 06 |
| `BranchPythonOperator` | 02 |
| `ShortCircuitOperator` | 07 |
| `FileSensor` | 02, 03 |
| `SQLExecuteQueryOperator` | 02, 05, 10 |
| `SQLCheckOperator` | 02, 03, 05, 06, 10 |
| `HttpOperator` | 10 |
| task mapping, `TaskGroup` | 09 |

**One line to finish:** "An operator is a ready-made kind of task. You choose the kind that fits the job, and Airflow takes care of when it runs, in what order, and what happens if it fails."
## Check yourself

Try to answer each question before you open it.

??? Why is the run red when the alert task succeeded?
Airflow judges a run by its last tasks. A final publish task that depends on the real work stays failed, so the alert and the cleanup cannot turn the run green after a failure.
???

??? What is dynamic task mapping?
You write one task and Airflow creates one copy per item, for example per file, at run time. Tomorrow's thirteenth file needs no code change.
???

??? Why keep the web address in a connection and not in the code?
The code never changes when the address does, and passwords or tokens stay out of the repository.
???
