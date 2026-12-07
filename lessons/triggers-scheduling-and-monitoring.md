---
title: Triggers, scheduling and monitoring
tag: Fabric
date: 2026-12-07
summary: Run pipelines on time, or when a file arrives, and know when they fail.
---

## Before you start

- A working pipeline.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A pipeline that only runs when you click is not finished. You need three things: **when it starts** (a trigger or schedule), **what to do when it fails** (retry and alert), and **a place to look** (Monitor).

## Steps: add a schedule

1. Open your pipeline.
2. At the top click **Schedule**.
3. Turn the schedule **On**.
4. Choose how often: every day, every hour, or certain weekdays.
5. Pick the time and the **time zone**. Set a start and end date.
6. Click **Apply**.

## Run when something happens

Instead of a clock you can use an **event trigger**. For example: run the pipeline when a new file lands in a storage folder. In Fabric, the event trigger is set up through **Activator** (see "Activator and alerts").

## Retries and timeouts

On each activity open **General**:

| Setting | Meaning | Good start |
|---|---|---|
| Retry | How many times to try again | 2 |
| Retry interval | Seconds to wait between tries | 60 |
| Timeout | Stop if it takes longer than this | A bit more than normal time |

A retry fixes a short network problem. It does not fix a real bug.

## Steps: find and read a failure

1. Click **Monitor** in the left menu.
2. Find the run with a red **Failed** status.
3. Click the run name. See the list of activities.
4. Click the red one, then the small **output** or **error** icon.
5. Read the message. Fix the cause. Click **Rerun** (you can rerun from the failed activity).

## Get an alert

Add an **Office 365 Outlook** or **Teams** activity connected to the **fail** arrow of your main activity. It sends a message when a step fails. Include the pipeline name and run ID in the message.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Trigger | What starts a pipeline. |
| Schedule | Start by the clock. |
| Retry | Try the step again after a failure. |
| Monitor | The page that lists all runs. |

## Where you use this in the projects

- [Bronze 1: the incremental load](https://maktratech.com/#/post/proj-05-bronze-core-banking) shows the bank pipelines and their control table.

## Check yourself

Try to answer first. Then open the answer.

??? Name two ways to start a pipeline.
A schedule (clock) or an event trigger, like a new file.
???

??? Where do you see failed runs?
The Monitor page.
???

??? Does a retry fix a coding bug?
No. It only helps with short problems like a network blip.
???
