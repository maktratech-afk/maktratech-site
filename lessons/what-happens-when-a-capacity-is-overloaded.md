---
title: What happens when a capacity is overloaded?
tag: Interview
date: 2026-12-07
summary: Smoothing, throttling and the exact steps you take, in a clear answer.
---

## The question

> Interview: "Users say Fabric is slow and some jobs fail. The capacity looks overloaded. What happens, and what do you do?"

## What the interviewer wants to hear

That you know smoothing and throttling, that you diagnose with data (not guesses), and that you give a short-term fix and a long-term fix.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"A capacity has a fixed amount of compute. Short spikes are fine, because Fabric **bursts** and then **smooths** the extra use over time. Interactive work is smoothed over a short window, and background work over up to 24 hours. If we keep using more than we have, the debt grows and **throttling** begins. First, interactive actions are delayed, then rejected, and if it gets very bad, background jobs are rejected too. To diagnose, I open the **Capacity Metrics app**, find the time of the spike, and sort items by capacity units used. Usually a few items are the cause. **Short term**, I pause or reschedule the heavy job, or scale the SKU up for a while. **Long term**, I tune the top jobs, spread the schedules and add alerts at 80 percent."

## Steps you would follow

1. Confirm throttling in the **Capacity Metrics app** (throttling and overage charts).
2. Find the **time window** and the **top items** by capacity units.
3. Check what started then: a refresh, a big notebook, a new report.
4. **Stop the bleeding:** pause the job, or scale up the capacity for now.
5. **Fix the cause:** tune the job, run OPTIMIZE, load incrementally, reduce refresh frequency.
6. **Prevent:** spread schedules, set alerts, review monthly.

## Follow-up questions

??? What is the difference between smoothing and bursting?
Bursting lets a job use more than the capacity size for a short time so it finishes fast. Smoothing spreads that use across time so you are billed against the average.
???

??? Does pausing a capacity clear the problem?
It clears the overage debt, but you pay for what was used, and all items on it stop working while it is paused.
???

??? How do you know a job is the cause and not a long-running idle session?
Look at the capacity units per item and per operation in the metrics app, and at the Monitor page for session length.
???

## Mistakes to avoid

- Buying a bigger capacity first without finding the cause.
- Not mentioning alerts and monitoring.
- Saying "Fabric just slows down". Name smoothing and throttling.

See also: [Smoothing, bursting and throttling](https://maktratech.com/#/post/smoothing-bursting-and-throttling) and [The Capacity Metrics app](https://maktratech.com/#/post/the-capacity-metrics-app).
