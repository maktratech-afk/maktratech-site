---
title: Streaming project: start here, Kafka in one page
tag: Project
date: 2026-12-07
summary: What the Kafka banking lab is, which project to choose, ports, habits and the words you need.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- A Windows laptop with 8 GB of memory or more (macOS works for Docker, but the commands in these lessons are written for Windows PowerShell)
- Admin rights to install programs
- About 15 GB of free disk space

## What you will build

You run a small bank's card system on your own laptop. Card payments flow into **Kafka**, a fraud desk reads them as they happen, and the payments are saved into a **PostgreSQL** database you can query. Everything runs in Docker, so there is nothing to install for Kafka or PostgreSQL.

There are two versions of the same lab. **Project A** sends the payments from a script. **Project B** sends them from a web page that looks like a card machine. Both are in this section, and both have an optional step that sends the stream to Microsoft Fabric.

## Which project?

|  | A: Scripts edition | B: Card Terminal edition |
|---|---|---|
| Who sends the payments | A script, 02_producer.py | A web page at localhost:8081, with a card machine, Start/Stop and fraud buttons |
| Best for | Learning each piece by running it and reading the code | Demonstrations and classes: easy to show, easy to repeat |
| Terminals needed | One per script, including the producer | One per script, but not for sending |
| Microsoft Fabric | Optional script | Optional script, with full steps and a test |
| Same in both | Kafka, the fraud desk, the analytics consumer, the PostgreSQL sink | Kafka, the fraud desk, the analytics consumer, the PostgreSQL sink |

If you are new to Kafka, start with **A**, then do **B**. If you are running a class, **B** is easier to demonstrate.

## The order to follow

1. Do **the setup lesson** once. It ends with a checklist.
2. Pick a project and open its lesson.
3. Follow the lesson from the top. It tells you how to get the project, start it, and what to see at every step.

## One project at a time

Both projects use the same container names and the same ports, so only one can run at once. To switch, go to the folder you were using and run:

```text
docker compose down
```

This removes the containers and keeps your data. Then follow the other lesson. To remove everything including data, use docker compose down -v.

## Addresses and ports

| Port | Address | What it is |
|---|---|---|
| 8080 | http://localhost:8080 | The Kafka web page: topics, messages, consumer groups |
| 8081 | http://localhost:8081 | The Card Terminal (Project B only) |
| 9092 | localhost:9092 | Kafka itself. The scripts connect here |
| 5432 | 127.0.0.1:5432 | PostgreSQL. Database bank_stream, user postgres, password postgres |

Type http, not https, for the two web pages.

## Four habits that prevent most problems

| Habit | Why |
|---|---|
| Start every Python command with py -3.15 | A laptop can have several Pythons. py -3.15 always runs 3.15. Plain python may run an older one |
| Open a new terminal for each script | Most scripts keep running until you press Ctrl+C |
| Run cd scripts before a script | The scripts are in the scripts folder. Running one from the wrong folder gives "can’t open file" |
| Run docker compose from the project folder | It reads docker-compose.yml from the folder you are in |

## Kafka in one page

Why a company uses Kafka: when many systems need each other’s data, connecting each pair gets out of hand. With Kafka everything writes to one place and everything reads from that one place.

![Without Kafka every system talks to every other. With Kafka everything talks to one log](img/x1_start_here-1.png)

Kafka is a **log**: messages are only ever added to the end, and each gets the next number. Unlike a normal message queue, a message is **not removed when it is read**. It stays until its retention time passes, so many readers can each read everything.

| Word | What it means in this lab |
|---|---|
| Broker | One Kafka server. The lab runs one |
| Topic | A named log of messages. The lab has two: card-authorisations (every payment) and fraud-alerts. Messages are only added, never changed |
| Partition | A slice of a topic. card-authorisations has 3. Each is its own ordered list, and the work is shared by partition |
| Offset | A message’s number inside its partition: 0, 1, 2 and so on. It only goes up |
| Key | Chosen by the sender. The same key always lands in the same partition. Here the key is the card number, so one card’s payments stay in order |
| Producer | A program that writes messages: the script or the Card Terminal |
| Consumer | A program that reads messages: the fraud desk, the analytics, the sink |
| Consumer group | Consumers sharing a topic’s partitions. Every group gets every message. Inside a group, one partition goes to one consumer, so 3 partitions means at most 3 useful consumers |
| Rebalance | Kafka handing the partitions out again when a consumer joins or leaves |
| Lag | How far behind a group is. Near zero means keeping up. Growing means it is not |
| Retention | How long Kafka keeps messages, read or not. The lab keeps 1 hour |
| Sink | A consumer that saves a stream into a database. Kafka moves events for days; a database keeps them for years |

**How the pieces fit:** a topic is made of partitions. The key decides which partition a message goes to. The offset is its position inside that partition. A consumer group shares the partitions among its members. Order is guaranteed inside one partition only, which is why the card number is the key.
## Check yourself

Try to answer each question before you open it.

??? Why use Kafka when two systems can call each other directly?
With many systems, point-to-point links multiply and every change breaks someone. With Kafka every system writes to one place and reads from that one place, so adding a reader needs no change to the writer.
???

??? Why does Kafka not delete a message once it is read?
Kafka is a log with retention. Many consumer groups can each read everything, at their own pace, and a new reader can replay history until the retention time passes.
???

??? What decides which partition a message goes to, and why does it matter?
The key. The same key always lands in the same partition, and order is guaranteed only inside one partition. Using the card number as the key keeps one card's payments in order.
???
