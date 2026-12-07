---
title: Gateways and scheduled refresh
tag: Power BI
date: 2026-12-07
summary: Let the Power BI cloud reach data on your own network, and refresh it on a schedule.
---

![A gateway between cloud and office](img/h-gateway.png)

## Before you start

- A published Import model that reads from a database or file on a company network.
- A Windows computer (or server) that is always on and can reach the data.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Power BI runs in the cloud. Your database may sit in a company building, not on the internet. A **gateway** is a small program on a computer inside your network. It is a safe doorway. The cloud asks the gateway, and the gateway fetches the data.

| Gateway | Meaning |
|---|---|
| **On-premises data gateway (standard)** | For a team. Install once on a server. Use it for many reports |
| **Personal mode** | For one person, on their PC. Not for production |
| **Virtual network (VNet) data gateway** | Microsoft runs it for you, for data sources in an Azure virtual network. No server to look after |

Cloud sources that are open to the internet (many Azure and SaaS sources) usually need **no gateway**.

## Steps: install a standard gateway

1. Download **On-premises data gateway** from the Microsoft website, onto a server (not a laptop).
2. Run the installer. Choose **On-premises data gateway (recommended)**.
3. Sign in with your work account.
4. Give the gateway a **name** and a **recovery key**. Save the key safely.
5. Finish. The gateway is now online.

## Steps: connect a model to it

1. In the Power BI service, click the **gear icon**, then **Manage connections and gateways**.
2. Click **New** and choose **On-premises**.
3. Pick your gateway. Enter a **connection name**, the server name, the database, and the sign-in details.
4. Click **Create**.
5. Open the model's **Settings**. Under **Gateway and cloud connections**, map each data source to the connection.

## Steps: schedule refresh

1. In the workspace click **...** next to the **semantic model**, then **Settings**.
2. Open **Scheduled refresh**. Turn it **on**.
3. Choose the frequency, time zone and times. (A Pro licence allows up to 8 refreshes a day. Premium or Fabric capacity allows more.)
4. Add an email for **failure notifications**.
5. Click **Apply**.
6. Click **Refresh now** to test it.

## When refresh fails

| Cause | What to check |
|---|---|
| The gateway is offline | The computer is off or the service stopped |
| Credentials expired | Update the password in the connection |
| Time-out | Query is too slow. Fix query folding or reduce data |
| Data source moved | Update the server name |

Open the **Refresh history** of the model to read the error text.

## Good habits

- Install the gateway on a **server**, not a laptop, and set up a **cluster** of two for safety.
- Use a **service account** with read-only rights for the connection.
- Do not refresh at the busiest minute of the source system.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Gateway | A program that lets the cloud reach data on your network. |
| Scheduled refresh | A timed reload of an Import model. |
| Recovery key | A key to restore the gateway on another computer. |

## Check yourself

Try to answer first. Then open the answer.

??? When do you need a gateway?
When the data source is on a private network and not reachable from the internet.
???

??? Why not run the gateway on a laptop?
The laptop may be off or asleep, and the refresh fails.
???

??? Where do you read refresh errors?
The Refresh history of the semantic model.
???
