---
title: Airflow 1: tasks, order, a real file pipeline and a quality gate
tag: Project
date: 2026-12-07
summary: Run the hello pipeline, the bank holidays load and the monthly credit bureau pipeline, and read every task.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson "Airflow lab: start Airflow" done and `docker compose ps` shows all five containers healthy
- You can log in at http://localhost:8082
- DBeaver connected to `bank_dw` on port 5433

## The folders, before the first pipeline

| Folder | What it holds |
|---|---|
| `dags/` | Every pipeline is one Python file here. Airflow reads this folder. |
| `data/` | What the bank receives from outside. `landing` is where files arrive. |
| `logs/` | Every task run writes down what happened. First place to look when something fails. |
| `include/` | Our own helper code. Not a pipeline. |
| `plugins/` | Where you would add your own extensions to Airflow. Empty on purpose. |
| `config/` | Airflow's settings file, `airflow.cfg`. |
| `sql/` | The SQL the tasks run, in separate files so a SQL person can read it. |
| `warehouse-init/` | Runs once, creates the warehouse tables. |

## Switch on a pipeline

Every pipeline starts switched off. Open the web page, find the pipeline in the list and flip the toggle. Labels in the page can differ a little between versions. The idea is always the same: open a pipeline, look at the **Graph**, look at the **Grid** of runs, click a task square to open its **Logs**.

### 1. `01_hello_pipeline.py` : tasks and order

**You learn:** a DAG is tasks plus the order between them. `>>` sets the order. A task can pass a value on.

> Note: A pipeline in Airflow is a list of tasks and the order they run in. Five tasks here. Two run side by side, because I put them in brackets.

**Do this:** open the file, then the **Graph**. Trigger it. Click `say_hello`, open **Logs**, find the line with the date. Then `build_message` and its log.

> Note: I wrote `{{ ds }}` in the file. Airflow filled in the run date before the command ran. That is called templating.

**Try this:** swap the order of two tasks in the last lines of the file, save, wait a few seconds, refresh the Graph.

**The code of 01_hello_pipeline.py**

Open `dags/01_hello_pipeline.py` in VS Code. This is the whole file:

```python
"""
01_hello_pipeline.py : the smallest useful pipeline. Start here.

It touches no database and no file. It only shows the three ideas
everything else is built from:
  1. a DAG is a set of tasks
  2. `>>` says which task runs before which
  3. a task can pass a value to the next one
"""

from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, task                               # DAG = the pipeline, task = a Python step
from airflow.providers.standard.operators.bash import BashOperator    # a task that runs a shell command
from airflow.providers.standard.operators.empty import EmptyOperator  # a task that does nothing (a marker)

# Everything inside this "with" block belongs to the DAG.
with DAG(
    dag_id="hello_pipeline",                    # the name shown in the web page
    description="The smallest pipeline: three ideas in five tasks",
    start_date=datetime(2026, 1, 1),            # the earliest date it could run for
    schedule=None,                              # None = never automatic, you trigger it by hand
    catchup=False,                              # do not run for past dates
    tags=["lesson", "start-here"],              # labels, to filter the list of DAGs
    default_args={                              # settings given to every task
        "retries": 1,                           # if a task fails, try once more
        "retry_delay": timedelta(seconds=10),   # wait 10 seconds before retrying
    },
):
    # A marker task: shows where the pipeline begins.
    start = EmptyOperator(task_id="start")

    # An operator task: run a shell command. {{ ds }} is today's run date,
    # filled in by Airflow before the command runs (this is "templating").
    say_hello = BashOperator(
        task_id="say_hello",
        bash_command='echo "Hello from Airflow. This run is for {{ ds }}"',
    )

    # A Python task. The @task line turns an ordinary function into a task.
    @task
    def count_to_three():
        numbers = [1, 2, 3]                     # ordinary Python
        print(f"counting: {numbers}")           # printed text appears in the task log
        return sum(numbers)                     # the returned value is passed to the next task

    # A second Python task that RECEIVES the value the first one returned.
    @task
    def build_message(total):
        message = f"the three numbers add up to {total}"
        print(message)
        return message

    # Another marker: where the pipeline ends.
    finish = EmptyOperator(task_id="finish")

    # Calling a @task function inside the DAG creates the task.
    # Passing one task's result into another also makes the second wait for the first.
    total = count_to_three()
    message = build_message(total)

    # The order. A list in brackets means "these run side by side".
    #   start, then say_hello and count_to_three together, then finish.
    start >> [say_hello, total]
    message >> finish
    say_hello >> finish
```

### 2. `06_reference_bank_holidays.py` : the classic Python task, and a check

**You learn:** the older `PythonOperator` style next to the newer `@task` style. A check task that fails the run if the data is wrong.

> Note: Same idea as `@task`, written the older way. You will see both in real projects.

**Do this:** trigger it. In DBeaver run `SELECT COUNT(*) FROM curated.bank_holidays;`

> Note: The file had 124 lines and the table has 123. The file lists one date twice and we keep one. The log says so.

Run this one before lesson 6, which reads this table.

**The code of 06_reference_bank_holidays.py**

Open `dags/06_reference_bank_holidays.py` in VS Code. This is the whole file:

```python
"""
06_reference_bank_holidays.py : load a small reference file into the warehouse.

Same job as a pipeline could do for any reference list. It also shows the
OLDER way of writing a Python task (PythonOperator) next to the newer
@task style used in the other files. Both do the same thing.
"""

import csv                                                      # reads the CSV file
from datetime import datetime                                   # dates

from airflow.sdk import DAG                                     # the pipeline
from airflow.providers.postgres.hooks.postgres import PostgresHook          # talks to PostgreSQL
from airflow.providers.standard.operators.python import PythonOperator      # the classic Python task
from airflow.providers.common.sql.operators.sql import SQLCheckOperator     # a task that checks a SQL result

DATA = "/opt/airflow/data"                                      # where the data folder is inside the container
WAREHOUSE = "bank_dw"                                           # the name of the database connection

def load_holidays():
    """Replace the holidays table with the contents of the CSV file."""
    hook = PostgresHook(postgres_conn_id=WAREHOUSE)             # connect using the saved connection
    with open(f"{DATA}/reference/bank_holidays.csv", newline="", encoding="utf-8") as f:
        rows = [(r["holiday_date"], r["holiday_name"], r["holiday_type"]) for r in csv.DictReader(f)]
    conn = hook.get_conn()                                      # open a connection
    try:
        with conn.cursor() as cur:
            cur.execute("TRUNCATE curated.bank_holidays")       # empty the table first
            cur.executemany(                                    # then insert every row
                "INSERT INTO curated.bank_holidays (holiday_date, holiday_name, holiday_type) "
                "VALUES (%s, %s, %s) ON CONFLICT (holiday_date) DO NOTHING", rows)
        conn.commit()                                           # save
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) FROM curated.bank_holidays")
            stored = cur.fetchone()[0]                          # what the table now holds
    finally:
        conn.close()
    # The file lists one date twice, so the table keeps one fewer row than the file has.
    print(f"read {len(rows)} rows from the file, stored {stored} "
          f"({len(rows) - stored} duplicate date skipped)")

with DAG(
    dag_id="reference_bank_holidays",
    description="Load the bank holiday list into curated.bank_holidays",
    start_date=datetime(2026, 1, 1),
    schedule=None,                                              # run by hand
    catchup=False,
    template_searchpath=["/opt/airflow/sql"],                   # where to find the .sql files
    tags=["lesson", "reference"],
):
    load = PythonOperator(task_id="load_holidays", python_callable=load_holidays)

    # Fails if the table has 100 rows or fewer, so a bad load is noticed.
    check = SQLCheckOperator(task_id="check_not_empty", conn_id=WAREHOUSE, sql="holidays_check.sql")

    load >> check
```

### 3. `02_bureau_monthly_load.py` : a real file pipeline

**You learn:** wait for a file, branch, load raw, gate, clean, remember. The sensor, the branch operator, the SQL operators, the check operator.

> Note: A partner sends a file every month. We wait for it. Did we load it already? If so, skip. If not, load it exactly as it came, check it, clean it, and write down that we did it.

**Do this:** trigger with month `202510`. Walk the Graph left to right. Open the **Logs** of `load_staging`. In DBeaver compare the two tables:

```sql
SELECT DISTINCT score_band FROM staging.bureau_scores_raw;   -- 10 spellings
SELECT DISTINCT score_band FROM curated.bureau_scores;       -- 5
```

**Then:** trigger the same month again. `skip_load` turns green and the rest is pink. "Running it twice is safe."

**Then:** trigger month `202511` with `max_missing_pct` set to `0.5`. The gate fails, everything after it stops, nothing reaches `curated`. "The gate did its job."

**Month `202603`** has dates like `03/04/2026`. The cleaning SQL turns them into real dates.

**The code of 02_bureau_monthly_load.py**

Open `dags/02_bureau_monthly_load.py` in VS Code. This is the whole file:

```python
"""
02_bureau_monthly_load.py : load one month of the credit bureau file.

A real pattern: a file arrives from an outside partner, and you must
  wait for it  ->  check you have not loaded it already  ->  load it raw
  ->  check it is sane  ->  clean it  ->  remember you loaded it.

Trigger it by hand and choose the month. The files for 202510 to 202609
are in data/landing/bureau. Months 202603 and 202608 use DD/MM/YYYY
dates, which the cleaning step handles.
"""

import os                                                       # checks a file exists
from datetime import datetime, timedelta                        # dates and durations

from airflow.sdk import DAG, Param, task, get_current_context   # pipeline, parameters, python tasks
from airflow.providers.postgres.hooks.postgres import PostgresHook          # talks to PostgreSQL
from airflow.providers.standard.operators.empty import EmptyOperator        # a marker task
from airflow.providers.standard.operators.python import BranchPythonOperator  # a task that CHOOSES a path
from airflow.providers.standard.sensors.filesystem import FileSensor        # a task that WAITS for a file
from airflow.providers.common.sql.operators.sql import (                    # tasks that run SQL
    SQLCheckOperator, SQLExecuteQueryOperator)

DATA = "/opt/airflow/data"                                      # the data folder, as seen inside the container
WAREHOUSE = "bank_dw"                                           # the saved database connection

def already_loaded():
    """Decide which path to take: skip the load, or do it."""
    month = get_current_context()["params"]["month"]            # the month you chose when triggering
    file_name = f"bureau_scores_{month}.csv"
    row = PostgresHook(postgres_conn_id=WAREHOUSE).get_first(   # ask the log table
        "SELECT 1 FROM ops.file_log WHERE source_system = 'bureau' AND file_name = %s",
        parameters=(file_name,))
    if row and not get_current_context()["params"]["force_reload"]:
        return "skip_load"                                      # loaded before: take the short path
    return "load_staging"                                       # new file: take the long path

with DAG(
    dag_id="bureau_monthly_load",
    description="Wait for a monthly bureau file, load it, check it, clean it",
    start_date=datetime(2026, 1, 1),
    schedule=None,                                              # triggered by hand: pick a month
    catchup=False,
    template_searchpath=["/opt/airflow/sql"],                   # where the .sql files are
    params={                                                    # the form shown when you press Trigger
        "month": Param("202510", type="string", pattern=r"^20\d{4}$",
                       description="Which month file to load, for example 202510"),
        "max_missing_pct": Param(5, type="number",
                       description="The gate fails if more than this % of scores are missing"),
        "force_reload": Param(False, type="boolean",
                       description="Load again even if this file was loaded before"),
    },
    default_args={"retries": 1, "retry_delay": timedelta(seconds=10)},
    tags=["lesson", "files", "bureau"],
):
    # 1. WAIT. Checks every 5 seconds for up to a minute for the file to exist.
    wait_for_file = FileSensor(
        task_id="wait_for_file",
        filepath=DATA + "/landing/bureau/bureau_scores_{{ params.month }}.csv",  # {{ }} is filled in at run time
        fs_conn_id="fs_default",                                # the connection that points at the file system
        poke_interval=5,                                        # look every 5 seconds
        timeout=60,                                             # give up after 60 seconds
        mode="poke",                                            # keep the task running while waiting
    )

    # 2. CHOOSE. Returns the task_id of the path to take.
    check_already_loaded = BranchPythonOperator(
        task_id="check_already_loaded", python_callable=already_loaded)

    # The short path does nothing: the file was loaded before.
    skip_load = EmptyOperator(task_id="skip_load")

    # 3. LOAD RAW. Copy the file as-is into the staging table (everything as text).
    @task
    def load_staging():
        month = get_current_context()["params"]["month"]
        file_name = f"bureau_scores_{month}.csv"
        path = f"{DATA}/landing/bureau/{file_name}"
        if not os.path.isfile(path):                            # never load a file that is not there
            raise FileNotFoundError(path)
        hook = PostgresHook(postgres_conn_id=WAREHOUSE)
        hook.run("TRUNCATE staging.bureau_scores_raw", autocommit=True)   # staging holds one month at a time
        hook.copy_expert(                                       # COPY is the fast way to load a file
            "COPY staging.bureau_scores_raw (bureau_ref, customer_ref, report_month, credit_score, "
            "score_band, active_loans_count, total_outstanding, enquiries_last_6m, "
            "dpd_30_plus_flag, generated_on) FROM STDIN WITH (FORMAT csv, HEADER true)", path)
        hook.run("UPDATE staging.bureau_scores_raw SET _source_file = %s",
                 autocommit=True, parameters=(file_name,))      # remember which file the rows came from
        rows = hook.get_first("SELECT COUNT(*) FROM staging.bureau_scores_raw")[0]
        print(f"loaded {rows} raw rows from {file_name}")
        return rows

    # 4. GATE. Fails, and stops everything after it, if the file looks wrong.
    quality_gate = SQLCheckOperator(
        task_id="quality_gate", conn_id=WAREHOUSE, sql="bureau_quality_gate.sql")

    # 5. CLEAN. The SQL file turns raw text into typed, tidy rows.
    build_curated = SQLExecuteQueryOperator(
        task_id="build_curated", conn_id=WAREHOUSE, sql="bureau_curated.sql")

    # 6. REMEMBER. Write the file name into the log so it is not loaded twice.
    log_file = SQLExecuteQueryOperator(
        task_id="log_file", conn_id=WAREHOUSE, sql="bureau_log_file.sql")

    # The two paths meet here. This task runs if at least one path succeeded
    # and none failed. Without this rule it would wait for BOTH paths.
    done = EmptyOperator(task_id="done", trigger_rule="none_failed_min_one_success")

    # Calling the @task function creates the task once.
    staged = load_staging()

    # The order, read left to right:
    #   wait, then choose. If new: load, gate, clean, log. If seen before: skip.
    #   Both paths end at "done".
    wait_for_file >> check_already_loaded >> [staged, skip_load]
    staged >> quality_gate >> build_curated >> log_file >> done
    skip_load >> done
```

## Check yourself

Try to answer each question before you open it.

??? What is a DAG?
A directed acyclic graph: tasks plus the order between them, with no loops. In Airflow a DAG is one Python file in the dags folder.
???

??? What is templating and what does {{ ds }} give you?
Airflow fills placeholders before a task runs. {{ ds }} becomes the run date, so a task works on the right day without hard-coding it.
???

??? Why is a quality gate placed before the cleaning step?
So bad data stops the run before it reaches the curated tables. The failing task is the gate working, not a bug.
???
