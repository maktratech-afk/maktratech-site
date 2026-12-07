---
title: Spark pools, sessions and starter pools
tag: Fabric
date: 2026-12-07
summary: Why your notebook waits to start, and how to make it start faster and cost less.
---

## Before you start

- You ran a notebook before (see "PySpark essentials in Fabric notebooks").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

When you press Run in a notebook, Fabric gives you a small group of computers, called a **Spark session**. The computers come from a **pool**. When you finish, the session stops.

| Word | Plain meaning |
|---|---|
| **Pool** | A set of computers that Spark can use |
| **Starter pool** | A pool that Microsoft keeps warm, so a session starts in a few seconds |
| **Custom pool** | A pool you design: node size and how many nodes |
| **Session** | Your own running copy of Spark, for your notebook |
| **Node** | One computer inside the pool |

## Why this matters

- A **starter pool** is the fastest way to begin. Use it while you learn.
- A **custom pool** starts a little slower, but you choose the size. You can also scale up and down (**autoscale**).
- A running session **uses capacity**, even when you are not typing. Stop it when you are done.

## Steps: change the pool for a workspace

1. Open your workspace and click **Workspace settings**.
2. Open **Data Engineering/Science**, then **Spark settings** (the name may be slightly different).
3. Look at **Pool**. You will see the starter pool and any custom pools.
4. To make a custom pool, click **New pool**. Give it a name, choose the **node size** and set the minimum and maximum number of nodes. Click **Create**.
5. Choose which pool is the default for the workspace.

## Steps: stop a session

1. Open the notebook. At the top, click the session status (it shows a small timer).
2. Click **Stop session**.

A session also stops by itself after it has been idle for a while (the default is around 20 minutes).

## High concurrency

If you have many small notebooks, **high concurrency mode** lets several notebooks share one session. You pay for fewer start-ups and use less capacity. It works best for notebooks that run one after the other in a pipeline.

## Tips

- Smaller node size is fine for small data. Do not pick a big pool just in case.
- Start sessions through **pipelines** with high concurrency when many notebooks run together.
- Check the Monitor page to see how long each session ran.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Spark session | Your running copy of Spark. |
| Starter pool | A ready-made pool that starts in seconds. |
| Autoscale | The pool adds or removes nodes by itself. |
| High concurrency | Several notebooks share one session. |

## Check yourself

Try to answer first. Then open the answer.

??? Why is a starter pool fast?
Microsoft keeps the computers ready, so the session starts in seconds.
???

??? What should you do when you finish a notebook?
Stop the session so it stops using capacity.
???

??? What does high concurrency mode do?
It lets several notebooks share one Spark session.
???
