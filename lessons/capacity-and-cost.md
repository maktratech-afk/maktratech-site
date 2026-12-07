---
title: Capacity, SKUs and cost
tag: Fabric
date: 2026-12-07
summary: What a Fabric capacity is, how the trial works, and how to avoid a surprise bill.
---

![Capacity as shared power](img/h-capacity.png)

## Before you start

- You read "What Microsoft Fabric is".

## The idea in plain words

A **capacity** is the computer power you rent for Fabric. Every job you run, a notebook, a pipeline, a report refresh, uses some of it.

![Capacity is shared by workspaces](img/b-capacity.png)

Many workspaces can share one capacity. If one job is very heavy, other jobs can become slow. That is why people watch their usage.

## Capacity sizes (SKUs)

Sizes are called **F SKUs**: F2, F4, F8, F16 and so on. The number is the power. Bigger number = more power = more cost.

| Size | Good for |
|---|---|
| Trial | Learning. Free for 60 days. |
| F2 to F8 | Small teams, learning, small projects |
| F16 and above | Bigger teams and heavy jobs |

Prices change. Always check the official Azure pricing page for today's price before you buy.

## The free trial

- The trial gives you a Fabric capacity for **60 days** at no cost.
- It is enough for every lesson on this site.
- When it ends, your items stay for a while, but you cannot run them without a capacity.

> Warning: Your trial is not unlimited. Do not start many heavy jobs at the same time. Run one thing, wait, then run the next.

## Pay-as-you-go: how to avoid a surprise

If you buy a paid capacity (F SKU) in Azure:

1. In the Azure portal, set a **budget alert** first. (The Azure project has a full lesson on this.)
2. **Pause** the capacity when you finish. A paused capacity does not charge for compute.
3. Check your **cost** page once a week.

The trial capacity cannot be paused, but it is free.

## Try it yourself

1. In Fabric, click your profile picture (top right).
2. Look for **Trial status** or **Free trial**. It shows how many days are left.
3. Open a workspace, click **Workspace settings**, then **License info**. You can see which capacity it uses.

## Words you will hear

| Word | Simple meaning |
|---|---|
| SKU | The size of a capacity, like F2 or F64. |
| CU | Capacity Unit. A measure of how much power a job uses. |
| Pause | Stop a paid capacity so it stops charging. |
| Throttling | Fabric slows your jobs when you use too much. |

## Where you use this in the projects

- [Account setup](https://maktratech.com/#/post/proj-01-account-setup) starts your trial.
- The Azure project has a lesson on [cost control](https://maktratech.com/#/post/az-01-cost-control).

## Check yourself

Try to answer first. Then open the answer.

??? What do you pay for in Fabric?
The capacity, which is the computer power for all your work.
???

??? What can you do to save money on a paid capacity?
Set a budget alert and pause the capacity when you are not using it.
???

??? How long is the Fabric trial?
60 days.
???
