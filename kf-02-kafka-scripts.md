---
title: Kafka project A: send card payments with scripts
tag: Project
date: 2026-12-07
summary: Start Kafka and PostgreSQL, run a producer, a fraud desk, an analytics consumer and a database sink.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lessons "Start here" and "Set up your PC" done: Docker Desktop shows Engine running
- Python 3.15 works with `py -3.15 --version`
- No other lab is running (Kafka lab B or the Airflow lab). Stop it with `docker compose down` in its folder

## 1. Before you start

Do the previous lessons first (start here, then set up your PC). It installs Docker, Python 3.15, VS Code and DBeaver.

1. Open **Docker Desktop** and wait until it says **Engine running**.
2. Download [kafka-banking-lab-scripts.zip](https://maktratech.com/project/kafka-banking-lab-scripts.zip) and save it to your Desktop, right-click it, choose **Extract All**, then **Extract**. It creates a folder with the same name.
3. In VS Code: **File** > **Open Folder**, choose that folder, **Select Folder**.
4. Open a terminal: **Terminal** > **New Terminal**. The prompt ends with the folder name.
5. Check you opened the right level. Both lines must print True:

```text
Test-Path scripts\common.py
Test-Path docker-compose.yml
```

**One project at a time.** The two projects use the same container names and ports. To switch, run docker compose down in the folder you were using, then start the other. down removes the containers and keeps your data.

### The three Docker commands

You never run docker-compose.yml yourself. It is a **recipe**: it lists the three programs (Kafka, the Kafka web page and PostgreSQL) and how to set them up. These commands read it from the project folder:

| Order | Command | What it does | When |
|---|---|---|---|
| 1 | `docker compose up -d` | Reads docker-compose.yml and starts the three containers. The first time only, it downloads them | Once, at the start |
| 2 | `docker compose ps` | Only shows what is running. It starts nothing | Any time, to check |
| 3 | `docker compose stop docker compose start` | Pauses all three, then resumes them. All data is kept | End of day, next day |

Now run the first two:

```text
docker compose up -d
docker compose ps
```

You need kafka healthy, kafka-ui up and postgres healthy. If kafka says starting, wait 30 seconds and run docker compose ps again.

**Open the Kafka web page now:** http://localhost:8080. You see the cluster **banking-lab** with **no topics yet**. Topics appear after step 2 of the run below, and messages after step 3.

**Python commands:** they all start with py -3.15, which always runs Python 3.15 even if the laptop has older versions. Do not use plain python.

## 2. The files

![The project in VS Code](img/x3_runbook_sc-1.png)

| File | What it does | You run it? |
|---|---|---|
| `docker-compose.yml` | Starts Kafka, the Kafka web page and PostgreSQL | via Docker |
| `requirements.txt` | The two Python libraries the scripts need | via pip |
| `scripts/common.py` | Shared settings and the fake card-payment generator | No |
| `scripts/db.py` | PostgreSQL connection and the table definition | No |
| `01_create_topics.py` | Creates the two Kafka topics | Yes, once |
| `02_producer.py` | Producer. Sends card payments into Kafka | Yes |
| `03_consumer_fraud.py` | Consumer. The fraud desk: reads payments, raises alerts | Yes |
| `04_consumer_analytics.py` | Consumer, second group. Running totals | Yes |
| `05_consumer_to_postgres.py` | Sink. Copies every payment into PostgreSQL | Yes |
| `06_inspect.py` | Shows partitions, offsets and lag | Yes, any time |

Every line of code has a comment explaining it. Open a file in VS Code and read it top to bottom alongside this runbook.

![What you will have running: one producer, three consumers, one database](img/x3_runbook_sc-2.png)

## 3. Run it

Each script runs in **its own terminal**, because most keep running until you press Ctrl+C. Open a new terminal with the **+** at the top right of the terminal panel. In every new terminal, run cd scripts first.

| Step | Terminal | Command | Where to look |
|---|---|---|---|
| 1 | 1 | `py -3.15 -m pip install -r requirements.txt` | Ends with Successfully installed (first time only) |
| 2 | 1 | `cd scripts py -3.15 01_create_topics.py` | Kafka web page > Topics: two topics |
| 3 | 1 | `py -3.15 02_producer.py` | Topics > card-authorisations > Messages |
| 4 | 2 | `py -3.15 03_consumer_fraud.py` | `*** ALERT lines. Topics > fraud-alerts` |
| 5 | 3 | `py -3.15 04_consumer_analytics.py` | Totals print every 200 payments |
| 6 | 4 | `py -3.15 05_consumer_to_postgres.py` | DBeaver: table card_auth_events |
| 7 | 5 | `py -3.15 06_inspect.py` | Offsets and lag per group |

The Kafka web page is **http://localhost:8080**.

### Step 3: the producer

Sends 5 card payments a second for 10 minutes. [injected] lines are fraud patterns sent on purpose. The card number is the message **key**, so each card always lands in the same partition.

![Terminal 1: the producer](img/x3_runbook_sc-3.png)

### Step 4: the fraud desk

Reads every payment and raises an alert for three patterns: one card in 3+ countries in 5 minutes, a payment of 200,000 or more, or 5+ attempts with 3+ declined. Alerts appear within a minute or two.

![Terminal 2: the fraud desk](img/x3_runbook_sc-4.png)

### Step 5: the analytics team

Reads the **same** payments as the fraud desk, but in a **different consumer group**. Both get every message and neither slows the other. That is the key difference between Kafka and a normal queue.

### Step 6: load into PostgreSQL

Creates the table card_auth_events and writes the payments into it, 200 rows at a time.

![Terminal 4: the sink writing to PostgreSQL](img/x3_runbook_sc-5.png)

## 4. Look at the data in DBeaver

**First time only: connect DBeaver to the database.** PostgreSQL is already running in Docker.

1. In DBeaver select **Database** > **New Database Connection**, choose **PostgreSQL**, then **Next**.
2. Enter the values below, then **Test Connection**. The first time, DBeaver offers to **download the PostgreSQL driver**: select **Download** and wait.

| Field | Value |
|---|---|
| Host | `127.0.0.1` |
| Port | `5432` |
| Database | `bank_stream` |
| Username | `postgres` |
| Password | `postgres` |

3. When it says **Connected**, select **OK**, then **Finish**.

![Illustration of the DBeaver connection screen with the values to enter](img/x3_runbook_sc-6.png)

**Then look at the data** (after the sink in step 6 has run):

1. In DBeaver, expand your connection > **Databases** > **bank_stream** > **Schemas** > **public** > **Tables**. Right-click **Tables** and choose **Refresh** (or press F5). card_auth_events appears.
2. Select **bank_stream**, then **SQL Editor** > **New SQL script**.
3. Paste a query, click inside it, and press **Ctrl+Enter** to run it.

```text
-- how many payments have arrived
SELECT COUNT(*) FROM card_auth_events;
 
-- payments and money by country
SELECT merchant_country, COUNT(*) AS payments, SUM(amount) AS total
FROM card_auth_events
GROUP BY merchant_country
ORDER BY payments DESC;
 
-- the fraud rule again, this time in SQL
SELECT card_id, COUNT(DISTINCT merchant_country) AS countries
FROM card_auth_events
GROUP BY card_id
HAVING COUNT(DISTINCT merchant_country) >= 3;
```

Run the COUNT twice a few seconds apart: it grows while the producer runs. The last query finds the same cards the fraud desk alerted on. The stream says what is happening; the database says what happened.

## 5. Two demonstrations

**Scaling.** With the producer running, open a new terminal and start the fraud desk a second time:

```bash
cd scripts
py -3.15 03_consumer_fraud.py
```

Both windows print **assigned partitions**: Kafka has split the 3 partitions between them. Start a third copy and each gets one. A fourth gets none and sits idle, because there are only 3 partitions. Press Ctrl+C on one and its partitions move to the others.

**Replay.** Press Ctrl+C on the analytics terminal, then start it with a new group name:

```text
py -3.15 04_consumer_analytics.py --group analytics-replay
```

A new group starts from the oldest message Kafka still holds, so it counts all the history again. Kafka keeps messages for 1 hour in this lab.

## 6. Stop, restart, reset

| To do this | Do this |
|---|---|
| Stop a script | Press Ctrl+C in its terminal |
| Stop Kafka and PostgreSQL, keep the data | `docker compose stop` |
| Start them again next time | `docker compose start` |
| Start completely fresh | `docker compose down -v, then docker compose up -d, then run Step 2 again` |
| Empty the table only | In DBeaver: TRUNCATE card_auth_events; |

## If Windows blocks the Kafka library

If a script stops with **An Application Control policy has blocked this file**, Windows on that laptop is blocking the Kafka library. Do not switch off Windows security on a company laptop. Run the scripts inside Docker instead, where that policy does not apply.

Replace py -3.15 with docker compose run --rm lab python, and run from the **project folder**, not from scripts:

| Instead of | Run |
|---|---|
| `py -3.15 01_create_topics.py` | `docker compose run --rm lab python 01_create_topics.py` |
| `py -3.15 02_producer.py` | `docker compose run --rm lab python 02_producer.py` |
| `py -3.15 03_consumer_fraud.py` | `docker compose run --rm lab python 03_consumer_fraud.py` |
| `py -3.15 04_consumer_analytics.py` | `docker compose run --rm lab python 04_consumer_analytics.py` |
| `py -3.15 05_consumer_to_postgres.py` | `docker compose run --rm lab python 05_consumer_to_postgres.py` |
| `py -3.15 06_inspect.py` | `docker compose run --rm lab python 06_inspect.py` |

The first run builds a small image, which takes a minute or two. After that each run starts in seconds. The pip install step is not needed: the libraries are inside the image. DBeaver and the Kafka web page work exactly the same.

## 7. If something fails

| You see | Do this |
|---|---|
| `can’t open file ... 01_create_topics.py` | You are in the wrong folder. Run cd scripts |
| `No module named confluent_kafka` | Run py -3.15 -m pip install -r requirements.txt from the project folder |
| `Connection refused or localhost:9092 errors` | Kafka is not up. Run docker compose ps, then docker compose up -d |
| `An Application Control policy has blocked this file` | Windows is blocking the Kafka library. Use the Docker way in the section above |
| `Microsoft Visual C++ 14.0 or greater is required` | An old copy of the lab folder. Use the current kafka-banking-lab.zip, where requirements.txt shows >= |
| `UNKNOWN_TOPIC_OR_PART` | Topics are missing. Run py -3.15 01_create_topics.py |
| A consumer prints nothing | The producer is not running, or that group already read everything. Start the producer |
| A 4th fraud desk does nothing | Expected. Only 3 partitions, so at most 3 consumers in one group |
| `could not connect to PostgreSQL` | Run docker compose ps. If postgres is missing, docker compose up -d |
| `database "bank_stream" does not exist` | The current sink creates it by itself. With an older copy, run docker exec -it postgres psql -U postgres -c "CREATE DATABASE bank_stream;" |
## Check yourself

Try to answer each question before you open it.

??? What does a consumer group do and what does lag tell you?
A consumer group shares the partitions of a topic among its members and every group receives every message. Lag is how far behind a group is: near zero means it keeps up, growing means it does not.
???

??? What happens when you stop and restart a consumer?
It continues from its last committed offset, so it neither loses messages nor reads them twice, unless it is a new group.
???

??? Why does the sink write to PostgreSQL?
Kafka keeps messages for a limited retention time. A database keeps the events for years and lets you answer questions with ordinary SQL.
???
