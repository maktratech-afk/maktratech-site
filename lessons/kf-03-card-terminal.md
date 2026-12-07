---
title: Kafka project B: the Card Terminal missions
tag: Project
date: 2026-12-07
summary: Run the stream from a card-machine web page, complete the missions, and reset the lab.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lessons "Start here" and "Set up your PC" done
- No other project running. Run `docker compose down` in the other project folder first
- Port 8081 free for the Card Terminal page

## 1. Before you start

Do the previous lessons first (start here, then set up your PC). It installs Docker, Python 3.15, VS Code and DBeaver.

1. Open **Docker Desktop** and wait until it says **Engine running**.
2. Download [kafka-banking-lab-app.zip](https://maktratech.com/project/kafka-banking-lab-app.zip) and save it to your Desktop, right-click it, choose **Extract All**, then **Extract**. It creates a folder with the same name.
3. In VS Code: **File** > **Open Folder**, choose that folder, **Select Folder**.
4. Open a terminal: **Terminal** > **New Terminal**. The prompt ends with the folder name.
5. Check you opened the right level. Both lines must print True:

```text
Test-Path scripts\common.py
Test-Path app\card_terminal.py
```

**One project at a time.** The two projects use the same container names and ports. If you ran the other project before, go to its folder and run docker compose down first. That removes its containers and keeps its data.

![The pieces of this project and how they connect](img/x4_runbook_ca-1.png)

## 2. Start everything

You never run docker-compose.yml yourself. It is a **recipe** listing the programs to run. These commands read it from the project folder:

| Order | Command | What it does | When |
|---|---|---|---|
| 1 | `docker compose up -d` | Reads docker-compose.yml and starts everything. The first time only, it downloads and builds | Once, at the start |
| 2 | `docker compose ps` | Only shows what is running. It starts nothing | Any time, to check |
| 3 | `docker compose stop docker compose start` | Pauses everything, then resumes it. All data is kept | End of day, next day |

Now run the first two:

```text
docker compose up -d
docker compose ps
```

The first run takes 1 to 2 minutes, because Docker builds the Card Terminal app. You want **four** containers: kafka and postgres healthy, kafka-ui and card-terminal up. If kafka says starting, wait 30 seconds and run docker compose ps again.

![Four containers running](img/x4_runbook_ca-2.png)

Install the Python libraries once. They are needed for the scripts in the missions, not for the Card Terminal itself:

```text
py -3.15 -m pip install -r requirements.txt
```

Open the two web pages:

| Address | What it is |
|---|---|
| http://localhost:8081 | The Card Terminal: the card machine and the traffic controls |
| http://localhost:8080 | The Kafka web page: topics, messages and consumer groups |

Type http, not https. At the top right of the Card Terminal, **Kafka connected** in green means it is ready. If it says Waiting for Kafka, give it 10 seconds. The app creates the Kafka topics by itself.

![The Card Terminal: card machine on the left, traffic controls and live feed on the right](img/x4_runbook_ca-3.png)

### The Card Terminal screen

| Part | What it does |
|---|---|
| Card machine (left) | One payment: choose card, shop, country, channel and amount, then Tap card. The green screen says APPROVED or DECLINED |
| Start / Stop | Sends payments automatically, non-stop |
| Speed slider | 1 to 50 payments a second |
| Fraud slider | What share of the automatic payments are fraud patterns |
| Inject fraud buttons | Send one fraud pattern now: impossible travel, high value, or card testing |
| Live feed | The latest payments, confirmed by Kafka, with the partition and offset each landed in |

### The files

| File | What it does |
|---|---|
| `docker-compose.yml` | Starts Kafka, the Kafka web page, PostgreSQL and the Card Terminal |
| `app/card_terminal.py` | The Card Terminal server. It is the producer: it writes payments into Kafka |
| `app/static/index.html` | The Card Terminal web page |
| `scripts/common.py` | Settings and the payment generator, shared by the app and the scripts |
| `scripts/db.py` | PostgreSQL connection and the table definition |
| `scripts/01_create_topics.py` | Creates the Kafka topics. The app also does this by itself |
| `scripts/02_consumer_fraud.py` | Consumer. The fraud desk: reads payments and raises alerts |
| `scripts/03_consumer_analytics.py` | Consumer, second group. Running totals |
| `scripts/04_consumer_to_postgres.py` | Sink. Saves every payment into PostgreSQL |
| `scripts/05_inspect.py` | Shows partitions, offsets and lag |
| `scripts/06_bridge_to_fabric.py` | Optional: sends the stream to Microsoft Fabric |
| `scripts/fabric_settings.py` | Optional: the three Fabric values the bridge needs |

Every line of code has a comment explaining it. Open a file in VS Code and read it top to bottom.

## 3. The missions

Each mission is one thing to do and one thing to see. **Each script runs in its own terminal**: open a new one with the **+** at the top right of the terminal panel, and run cd scripts first.

### Mission 1: send a payment

1. In the Card Terminal choose a card, for example 10023, and type the amount 1249.
2. Press **Tap card**. The screen says **APPROVED** with an auth number.
3. In the Kafka web page: **Topics** > card-authorisations > **Messages**. Your payment is the newest message.

Look at three columns. **Key** is the card number. **Partition** is which of the 3 partitions it landed in. **Offset** is its position in that partition. Tap the same card again: it lands in the **same partition**. That is the key at work.

Type 600000 and tap: **DECLINED**, code 61, over the limit. A declined payment still goes into Kafka, because the bank records every decision.

### Mission 2: catch the fraud

1. In a new terminal, start the fraud desk:

```bash
cd scripts
py -3.15 02_consumer_fraud.py
```

2. In the Card Terminal press **Start**, then press **Impossible travel**, **High value** and **Card testing**.

The fraud desk prints *** ALERT lines. The card numbers match the ones the Card Terminal reports under the buttons. The app sent fraud into Kafka, the fraud desk found it by reading from Kafka, and neither knows the other exists.

![The fraud desk raising alerts](img/x4_runbook_ca-4.png)

### Mission 3: scale it

With automatic traffic running, open a new terminal and start the fraud desk **a second time**, with the same command. Each copy prints which partitions it received.

| Copies running | What happens |
|---|---|
| 1 | It reads all 3 partitions |
| 2 | Kafka splits the 3 partitions between them within a few seconds |
| 3 | One partition each |
| 4 | The fourth gets none and sits idle: only 3 partitions to share |

Press **Ctrl+C** on one and its partitions move to the others. That is Kafka handling a failed server, with nothing configured.

### Mission 4: keep it in a database

**Connect DBeaver first (once).** PostgreSQL is already running in Docker.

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

**Then start the sink** in a new terminal:

```bash
cd scripts
py -3.15 04_consumer_to_postgres.py
```

![The sink saving payments into PostgreSQL](img/x4_runbook_ca-5.png)

**Then look at the data.** In DBeaver expand your connection > **Databases** > **bank_stream** > **Schemas** > **public** > **Tables**, right-click **Tables** and choose **Refresh** (F5). Open a **SQL Editor** > **New SQL script**, paste a query, click inside it and press **Ctrl+Enter**:

```text
-- how many payments have been saved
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

Run the COUNT twice a few seconds apart: it grows while the Card Terminal sends. The last query finds the same cards the fraud desk alerted on. The stream says what is happening; the database says what happened.

### Mission 5: look inside Kafka

```bash
cd scripts
py -3.15 03_consumer_analytics.py
py -3.15 05_inspect.py
```

The analytics consumer reads the **same** payments as the fraud desk, in a **different consumer group**. Both get every message and neither slows the other. 05_inspect.py shows each partition’s offsets and the **lag** of each group: how far behind it is. Zero means keeping up.

**Replay:** stop the analytics consumer, then start it with a new group name. A new group starts from the oldest message Kafka still holds, so it counts all the history again. Kafka keeps messages for 1 hour in this lab.

```text
py -3.15 03_consumer_analytics.py --group analytics-replay
```

## 5. Stop, restart, reset

| To do this | Do this |
|---|---|
| Stop a script | Press Ctrl+C in its terminal |
| Stop sending payments | Press Stop in the Card Terminal |
| Stop everything, keep the data | `docker compose stop` |
| Start it again next time | Open Docker Desktop, then docker compose start |
| Switch to the other project | `docker compose down here, then start the other one` |
| Start completely fresh | `docker compose down -v, then docker compose up -d` |
| Empty the database table only | In DBeaver: TRUNCATE card_auth_events; |
| Send automatically as soon as it starts | In docker-compose.yml set AUTO_START: "true" for card-terminal |

## 6. If Windows blocks the Kafka library

If a script stops with **An Application Control policy has blocked this file**, Windows on that laptop is blocking the Kafka library. Do not switch off Windows security on a work laptop. Run the scripts inside Docker instead. The Card Terminal already runs in Docker, so it is never affected.

Run from the **project folder**, not from scripts, and replace py -3.15 with docker compose run --rm lab python:

| Instead of | Run |
|---|---|
| `py -3.15 02_consumer_fraud.py` | `docker compose run --rm lab python 02_consumer_fraud.py` |
| `py -3.15 03_consumer_analytics.py` | `docker compose run --rm lab python 03_consumer_analytics.py` |
| `py -3.15 04_consumer_to_postgres.py` | `docker compose run --rm lab python 04_consumer_to_postgres.py` |
| `py -3.15 05_inspect.py` | `docker compose run --rm lab python 05_inspect.py` |
| `py -3.15 06_bridge_to_fabric.py` | `docker compose run --rm lab python 06_bridge_to_fabric.py` |

The first run builds a small image, which takes a minute or two. No pip install is needed.

## 7. If something fails

| You see | Do this |
|---|---|
| The Card Terminal does not open | Run docker compose ps. If card-terminal is missing, run docker compose up -d. If it keeps restarting, run docker logs card-terminal --tail 20 |
| Waiting for Kafka stays on | Wait 30 seconds, then check kafka is healthy in docker compose ps |
| `failed to calculate checksum ... /scripts/common.py: not found` | You ran docker compose from the wrong folder. Run it from the folder that contains scripts, app and docker-compose.yml |
| `container name "/kafka" is already in use` | The other project is still there. Run docker compose down in its folder, or docker rm -f kafka kafka-ui postgres card-terminal |
| `An Application Control policy has blocked this file` | Use the Docker way in section 6 |
| `can’t open file ... 02_consumer_fraud.py` | You are in the wrong folder. Run cd scripts |
| `No module named confluent_kafka` | Run py -3.15 -m pip install -r requirements.txt from the project folder |
| `Microsoft Visual C++ 14.0 or greater is required` | An old copy of a project with fixed library versions. Use the zip linked in this lesson |
| The fraud desk prints nothing | Nothing is being sent. Press Start or an Inject fraud button in the Card Terminal |
| A fourth fraud desk does nothing | Expected. Only 3 partitions, so at most 3 consumers in a group |
| `could not connect to PostgreSQL` | Run docker compose ps. If postgres is missing, run docker compose up -d |
| Port 8080, 8081, 9092 or 5432 in use | Another program has it. Change the left-hand number in docker-compose.yml |
| Bridge: still has PASTE-... placeholders | Fill in scripts/fabric_settings.py and save it |
| Bridge: an error mentioning SASL or authentication | The connection string or topic is wrong. Copy them again from the Kafka tab, not the Event Hub tab |
| Bridge: timed out or transport failure | The laptop cannot reach Fabric on port 9093. A company firewall may block it: try another network, or ask IT to allow outbound port 9093 |
| Bridge: sent to Fabric stays at 0 | Is the Card Terminal sending? The bridge only forwards new payments unless you add --from-start |
| Fabric: Data preview stays empty | Check the eventstream is published and in Live view, and that you copied the values from this eventstream |
## Check yourself

Try to answer each question before you open it.

??? How do you show Kafka behaviour in a demo?
Use the Card Terminal: start the stream, press the fraud buttons, and watch the fraud desk, the Kafka web page and the database change. Stopping the sink and starting it again shows that it catches up from its offset.
???
