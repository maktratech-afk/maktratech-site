---
title: Send the Kafka stream to Microsoft Fabric
tag: Project
date: 2026-12-07
summary: Add a bridge consumer that forwards payments to a Fabric Eventstream and test it end to end.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Lesson "Kafka project B" done, or project A with the Fabric script from its folder
- A Microsoft Fabric trial or capacity (see the Fabric project in the Interview section)
- Docker running with the Kafka lab started

## What this adds

Nothing in the lab changes. One more consumer reads the same stream and forwards each payment to Microsoft Fabric. Kafka has the history, Fabric turns it into a table you can query and chart.

## Step by step: send the stream to Microsoft Fabric

The same payments can also flow into a Fabric Eventstream and be stored in an Eventhouse. You need a Fabric workspace.

Fabric cannot connect to the Kafka on your laptop, because your laptop is not on the internet. So the bridge script works the other way round: it **reads** each payment from your local Kafka and **sends** it to Fabric. Fabric’s Eventstream understands the Kafka protocol, so no Microsoft library is needed.

|  | Apache Kafka source | Custom endpoint (used here) |
|---|---|---|
| Direction | Fabric pulls from your Kafka | Your laptop pushes to Fabric |
| Needs | A Kafka that Fabric can reach over the internet | Only that your laptop can reach the internet |
| Works for a laptop Kafka? | No | Yes |

Both are real time. Only the direction of the connection differs.

### A. Create an Eventhouse

1. In your Fabric workspace select **New item**, search **Eventhouse**, and select it.
2. Name it eh_kafka_lab and select **Create**. A KQL database with the same name is created inside it.

### B. Create an Eventstream with a custom endpoint

1. Select **New item**, search **Eventstream**, name it es_kafka_cards, and select **Create**.
2. Select **Custom endpoint** (the **Use custom endpoint** button, or **Add source** > **Custom endpoint**), name it src_kafka_bridge, and select **Add**.

You see a Source box joined to a Stream box. A small warning triangle on the Source is normal: it goes away when the first payments arrive.

### C. Add the destination and publish

1. Select the **+** to the right of the stream box, or **Add destination**, and choose **Eventhouse**.

| Field | Value |
|---|---|
| Destination name | `dest_eh_kafka_lab` |
| Data ingestion mode | Event processing before ingestion |
| Eventhouse | `eh_kafka_lab` |
| KQL Database | `eh_kafka_lab` |
| Destination table | Create new: kafka_card_auth |
| Input data format | Json |

2. Select **Save**, then the green **Publish** button at the top right. Wait until the banner about unpublished changes disappears.

The table kafka_card_auth is created when the first payments arrive.

### D. Copy the three values

1. In the eventstream switch the **Edit / Live** toggle at the top right to **Live**.
2. Select the **Source** tile. A **Details** pane opens at the bottom of the screen.
3. Choose the **Kafka** tab, not Event Hub, then **SAS Key Authentication** in the left list.
4. Copy these three values with the copy icon next to each:

| Value | Looks like |
|---|---|
| Bootstrap server | `xxxxxxxx.servicebus.windows.net:9093` |
| Topic name | `xxxxxxxx_eh` |
| Connection string-primary key | starts with Endpoint=sb:// |

The connection string is a **password**. Anyone who has it can send data into your eventstream. If your screen is shared, hide it with the eye icon before copying.

### E. Paste them into the project

1. In VS Code open scripts/fabric_settings.py.
2. Replace each PASTE-...-HERE with the matching value. Keep the quotes. Save with **Ctrl+S**.
3. Check the three values without showing the secret. Each line must end in **OK**:

```bash
cd scripts
py -3.15 -c "import fabric_settings as f; print('bootstrap', 'OK' if f.FABRIC_BOOTSTRAP.endswith(':9093') else 'CHECK'); print('topic', 'OK' if f.FABRIC_TOPIC.endswith('_eh') else 'CHECK'); print('connection string', 'OK' if f.FABRIC_CONNECTION_STRING.startswith('Endpoint=sb://') else 'CHECK')"
```

Do not share this file once it is filled in.

### F. Run the bridge

Start the bridge in its own terminal and **leave it running**:

```bash
cd scripts
py -3.15 06_bridge_to_fabric.py
```

It forwards **new** payments only. Add --from-start to also send the last hour of history. Two bridges at once would split the payments between them, so run only one.

![The bridge sending payments to Fabric](img/x4_runbook_ca-6.png)

### G. Test: find the same payment on both sides

1. With the bridge running, tap a card in the Card Terminal, for example card 10023 and amount 1249. Note the **auth number** on the green screen, for example 6663583e.
2. In Fabric open the eventstream in **Live** view and select the **Stream** tile. The **Data preview** fills with payments.
3. Open the Eventhouse eh_kafka_lab, then a KQL queryset, and run:

```kql
kafka_card_auth
| where auth_id startswith "6663583e"
```

Use your own auth number. The payment you tapped comes back, with the same card, shop and amount.

![The tapped payment, found in Fabric by its auth number](img/x4_runbook_ca-7.png)

Two more queries:

```kql
// the count grows while the Card Terminal sends
kafka_card_auth
| count
 
// the fraud rule, now running in Fabric
kafka_card_auth
| where todatetime(event_ts) > ago(10m)
| summarize countries = dcount(merchant_country) by card_id
| where countries >= 3
```

Press **Impossible travel** in the Card Terminal, run the last query again, and that card appears. The same stream is now doing fraud detection in two places.

## Check yourself

Try to answer each question before you open it.

??? Why add another consumer instead of changing the producer?
Because that is the point of Kafka. A new consumer group reads the same log at its own pace, so the card system and the fraud desk are not touched.
???
