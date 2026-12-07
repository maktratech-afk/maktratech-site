---
title: Gold 3: the real-time card stream with Eventstream, Eventhouse and KQL
tag: Project
date: 2026-12-07
summary: Stream simulated card authorisations into an Eventhouse, query them in KQL, and raise a fraud alert.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Gold 1 done: `wh_gold` exists
- [Realtime_KQL_Queries.kql](https://maktratech.com/project/Realtime_KQL_Queries.kql) and [card_auth_simulator.py](https://maktratech.com/project/card_auth_simulator.py) downloaded
- The Fabric folder `05_realtime` created in Bronze 1
- No streaming experience is needed. The lesson explains it first

## Part 4: The real-time card stream

### Step 12: Explain why this is a different problem

"Everything we have built runs on a schedule. The master pipeline fires at 2am, loads yesterday, and by 8am the reports are right. For a branch manager asking about last month, that is perfect."

"Now a different question. A card is used in Mumbai at 09:15, then in London at 09:17. That is fraud, and the bank has about ninety seconds to block the card. A nightly pipeline tells you tomorrow morning, and tomorrow morning is useless."

|  | Batch path | Real-time path |
|---|---|---|
| Trigger | A schedule | Each event arriving |
| Latency | Hours | Seconds |
| Storage | Delta tables in a lakehouse | Eventhouse, a KQL database |
| Language | SQL and PySpark | KQL |
| Answers | What happened? | What is happening? |
| Our example | Posted transactions | Card authorisations |

> Interview: **The distinction many people miss.** "A card authorisation is not a transaction. The authorisation is the moment the card is presented and the bank says yes or no. Only later, sometimes days later, does it settle and become a transaction in the core banking system. So the same card activity appears twice in our platform, at two different moments. The stream asks ‘should we allow this?’ The batch table records ‘this is what we allowed.’"

![The real-time path, end to end](img/gd-4.png)

### Step 13: Create the Eventhouse

- In ws-bank-dev, select **New item**, search for **Eventhouse**, and select it.
- Name: eh_bank_realtime. Select **Create**.

- It creates a KQL database inside with the same name. Move the Eventhouse into the 05_realtime folder.

"This is a different kind of database. A lakehouse holds Delta files and a warehouse holds tables, both built for large batches. An Eventhouse is built for events arriving one at a time, continuously, and it is queried with KQL instead of SQL."

### Step 14: Create the Eventstream

- Select **New item**, search for **Eventstream**, name it es_card_auth, and select **Create**. Move it into 05_realtime.
- On the ribbon select **Add source**  > **Custom endpoint**. Name it src_card_simulator and select **Add**.

- Select the **+**  to the right of the stream box, or **Add destination**  > **Eventhouse**, and fill in:

| Field | Value |
|---|---|
| Destination name | `dest_eventhouse` |
| Data ingestion mode | Event processing before ingestion |
| Workspace | `ws-bank-dev` |
| Eventhouse | `eh_bank_realtime` |
| KQL Database | `eh_bank_realtime` |
| Destination table | `card_auth_raw  (type it, it is new)` |
| Input data format | Json |

- Select **Save**, then the green **Publish**  button at the top right.

A warning saying no schema is mapped is expected before any events arrive, and it clears once they do. The banner about changes going live means the canvas is a draft until you publish.

"A custom endpoint means anything can send here. Fabric gives us an address that speaks the Event Hubs protocol, so any application that can talk to Event Hubs can push events in."

### Step 15: Get the connection string

**This is the step that catches people out.** The connection details only exist after publishing, and only in Live view. They are not in the edit canvas, and the three-dot menu on the source tile shows only Delete.

- Publish the Eventstream if you have not already.
- Switch the **Edit / Live**  toggle at the top right to **Live**.

- Select the src_card_simulator tile on the canvas, or in the left pane under **Sources**.
- A **Details**  pane appears at the **bottom of the screen**, with three protocol tabs: **Event Hub**, **AMQP**, **Kafka**.

- On the **Event Hub**  tab, open **SAS Key Authentication**  and copy **Connection string-primary key**. It starts with Endpoint=sb://.

Use the connection string, not the primary key on its own. The connection string holds the server address, the key name, the key and the hub name in one line, which is what the simulator expects.

**Hide the keys with the eye icons before sharing your screen.** Anyone who copies that string can send events into your stream. In a real bank it would live in Key Vault, not in a notebook.

"Three protocols on offer: Event Hub, AMQP and Kafka. Same pipe, three ways to talk to it. Our simulator uses the Event Hubs SDK, so we take the first. A Kafka producer could send to the same stream using the Kafka tab."

### Step 16: Run the simulator

- Create a **Notebook**  named nb_card_simulator and move it to 05_realtime. No lakehouse needs attaching, because this notebook only sends events.
- In cell 1, install the library and wait for it to finish. It restarts the kernel, which is normal.

```text
%pip install azure-eventhub
```

- In cell 2, paste the whole of card_auth_simulator.py and set the connection string at the top:

```text
CONNECTION_STRING = "<paste the Event Hub connection string here>"
```

- Set RUN_MINUTES = 3 for a quick demo, then run cell 2.

**The order matters every time.** Cell 1, wait for the kernel restart, then cell 2. Running cell 2 first gives ModuleNotFoundError: No module named azure.eventhub. The install does not survive a session restart, so run cell 1 again after any reconnect.

**The permanent fix**, worth doing once: create a Fabric **Environment** item with azure-eventhub as a library and attach it to the notebook. Then no install is needed at all.

**What the simulator sends.** 10 card authorisations a second. 95% domestic, 5% foreign, about 7% declined. And 2% of the time it injects a deliberate fraud pattern: the same card in three countries within seconds, a payment between 200,000 and 900,000, or six rapid-fire e-commerce attempts. Those are what the alert will catch.

- Open a second browser tab on es_card_auth in **Live view**, select the stream tile, and watch the **Data preview**  fill.

"Nobody scheduled this. No pipeline run, no trigger, no 2am job. The events are arriving as they happen, and the latency is seconds."

### Step 17: Query the stream with KQL

**Where:** eh_bank_realtime > select the KQL database > **New KQL queryset**. The full set is in Realtime_KQL_Queries.kql.

"This is KQL, not SQL. There is no SELECT and no FROM. You start with the table, then pipe it through steps. It reads like a sentence, and it is built for questions about time."

```kql
card_auth_raw
| count
```

Run it twice a few seconds apart and the number climbs.

**The casting problem, and the lesson in it.** event_ts arrived as a string, because the JSON was ingested without a schema. Any time filter on it fails with "cannot compare values of types string and datetime". The fix in a query is todatetime():

```kql
card_auth_raw
| where todatetime(event_ts) > ago(10m)
| summarize countries = dcount(merchant_country),
            country_list = make_set(merchant_country),
            auths = count()
    by card_id
| where countries >= 3
| order by countries desc
```

"That is the fraud rule: one card, three or more countries in ten minutes. A card cannot be in Mumbai and London at once. The simulator injects this deliberately, so you should see a few."

**The proper fix** is at ingestion: use **Associate event schema** on the Eventstream with sample_event.json, or set the table’s ingestion mapping so event_ts is typed as datetime. "Fix it once at ingestion, or pay for it in every query forever. That is the same lesson as the whole week."

```text
ago(1m) is worth pointing out too. In SQL that is date arithmetic in a WHERE clause. In KQL it is a word, because this language assumes every question is about a window of time.
```

### Step 18: The dashboard and the alert

- Create a **Real-Time Dashboard**  named rtd_card_monitoring and move it to 05_realtime.
- Add a data source pointing at eh_bank_realtime.

- Add six tiles. The queries are in Section 5 of Realtime_KQL_Queries.kql.

| Tile | Visual | Shows |
|---|---|---|
| 1 | Stat | Authorisations in the last minute |
| 2 | Pie chart | Approved against declined |
| 3 | Time chart | Volume over fifteen minutes |
| 4 | Column chart | Decline rate by channel |
| 5 | Table | Suspected fraud, multi-country cards |
| 6 | Table | Large payments |

- Turn on **Auto refresh**, set it to 30 seconds, and **Save**.

"This is not Power BI. Power BI reads Gold on a schedule and answers what happened. This reads the Eventhouse every thirty seconds and shows what is happening. A fraud desk watches this screen all day."

**Then make the dashboard unnecessary**, which is the point of Activator: "A dashboard needs someone watching it. At 3am nobody is."

- On tile 5, select the **...**  and choose **Set alert**.
- Condition: when the number of rows is greater than 0. Check every 1 minute. Action: send an email or a Teams message. Save it to a new Activator item named act_card_fraud, and move that to 05_realtime.

Within a few minutes an email should arrive, because the simulator injects a fraud pattern about 2% of the time. Watch the email land while the simulator is still running.

"Nobody was watching a screen. The event arrived, the condition matched, the alert went out. In a real bank the action would not be an email, it would be an API call that blocks the card before the next authorisation."

**Two honest caveats.** The email can take a few minutes, because Activator checks on an interval rather than instantly. And our rule is crude: three countries in ten minutes. A real fraud engine scores dozens of signals. But the mechanism is identical.

### Step 19: The summary back to Gold

This is the dashed line on the architecture diagram, and it closes the loop.

"The Eventhouse holds every authorisation and answers what is happening now. But a monthly report on card decline rates does not belong there. So we summarise the stream and push it into Gold, where it sits beside the other facts and joins to the same dimensions."

The KQL summary is Section 6 of Realtime_KQL_Queries.kql. Run it in the Eventhouse, then load the result into wh_gold as fct_card_auth_hourly.

**The closing line for the whole session:** "Both paths now land in the same place. The batch path brought transactions through Bronze, Silver and Gold overnight. The real-time path brought authorisations through the Eventstream and Eventhouse in seconds. Different tools, different latency, same star schema at the end. The fraud desk watches the dashboard. The finance team reads Power BI. Nobody argues about which number is right."
