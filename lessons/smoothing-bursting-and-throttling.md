---
title: Smoothing, bursting and throttling
tag: Fabric
date: 2026-12-07
summary: Why a short spike is OK, and what happens when you keep going over your limit.
---

## Before you start

- Read "Capacity, SKUs and cost".

## The idea in plain words

A capacity has a fixed amount of power per second. But real work comes in spikes. Fabric uses three ideas to deal with that.

![Smoothing and throttling](img/b-throttle.png)

| Idea | Meaning |
|---|---|
| **Bursting** | A job can use more than your size for a short time, so it finishes fast |
| **Smoothing** | The extra use is **spread over time** and counted later. Interactive work is spread over a short window (about 5 minutes). Background work is spread over up to 24 hours |
| **Throttling** | If you keep using more than you have, Fabric starts to slow or reject new work |

## A simple story

You pay for 64 units. A notebook needs a lot for 2 minutes. Bursting lets it run fast. Smoothing says "we will count this over the next hours". If the rest of the day is quiet, you never feel it. If you do this all day, the debt grows. Then throttling starts.

## The throttling stages (simplified)

| How far ahead the debt is | What happens |
|---|---|
| Up to about 10 minutes | Nothing. This is the free "overage protection" |
| 10 to 60 minutes | **Interactive** actions are delayed a little |
| 60 minutes to 24 hours | **Interactive** actions are rejected. Background jobs still start |
| More than 24 hours | **Background** jobs are rejected too |

These numbers come from Microsoft's documentation at the time of writing. Check the current page "Fabric throttling" for updates.

## What you see as a user

- Reports are slow or show an error.
- Notebooks wait or fail to start.
- A message about the capacity being over its limit.

## How to get out

1. Find the heavy items in the **Capacity Metrics app**.
2. **Pause** big jobs or run them later.
3. **Scale up** the SKU for a while (and scale back).
4. Wait. Debt falls as the capacity gets quiet. For a faster fix, **pause and resume** the capacity (this clears the debt, but you pay for it).

## How to avoid it

- Spread schedules across the day. Do not start everything at midnight.
- Tune the top five jobs.
- Set **alerts** on the capacity at 80 or 90 percent use.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Bursting | Using more than your size for a short time. |
| Smoothing | Spreading the use over time. |
| Throttling | Slowing or rejecting work when over the limit. |
| Overage | Use above what the capacity has. |

## Check yourself

Try to answer first. Then open the answer.

??? What is smoothing?
Spreading a short high use over a longer time so a spike does not hurt.
???

??? Which kind of work is rejected first when you are far over the limit?
Interactive actions.
???

??? Give one way to stop throttling.
Tune or reschedule heavy jobs, scale up the capacity, or wait for the debt to clear.
???
