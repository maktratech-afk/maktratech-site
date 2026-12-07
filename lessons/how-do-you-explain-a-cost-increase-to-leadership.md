---
title: How do you explain a cost increase to leadership?
tag: Interview
date: 2026-12-07
summary: A short, honest way to explain what happened, why, and what you will do.
---

## The question

> Interview: "Our Fabric bill went up 40 percent this month. How do you explain it to the leadership team?"

## What the interviewer wants to hear

Clear facts first, a simple reason, a plan, and no jargon. Not defensive.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I would not go in with a long technical story. I would give leadership **four things**. **One, the fact:** the bill rose by 40 percent, which is X dollars. **Two, the cause:** I checked the usage data. The increase came from [for example] a new daily load that refreshes every ten minutes and a notebook that scans the full table. **Three, the value:** this also gave the sales team their live dashboard. **Four, the plan:** we will tune the two biggest jobs, move the refresh to hourly, and set alerts at 80 percent, which I expect to save about [range]. I will report back next month with the numbers."

## Steps to prepare

1. **Get the numbers** from the Capacity Metrics app and the Azure cost view: this month vs last month.
2. Find the **top items** by capacity use. Group them by project or team.
3. Separate **planned growth** (new project, more users) from **waste** (idle sessions, duplicated refreshes).
4. Estimate the **saving** for each fix, as a range.
5. Prepare **one slide or one page**: a small chart, three bullets, one ask.

## A one-page layout

| Section | Content |
|---|---|
| What changed | +40 percent, the amount |
| Why | Top 3 causes with numbers |
| What we got | The business value of the new work |
| What we will do | 3 actions, owner, date, expected saving |
| What we need | A decision, if any |

## Follow-up questions

??? Is this a one-time spike or the new normal?
Say which, with evidence. If part is permanent, say so, and show the plan for the rest.
???

??? Could we have caught it earlier?
Say yes if true, and show the alert you added.
???

??? Should we buy a smaller capacity?
Say what the data shows. Right-size only after tuning, and keep headroom for peaks.
???

## Mistakes to avoid

- Using jargon like "CU smoothing" with leaders.
- Hiding or blaming. Own it, then fix it.
- No numbers.

See also: [Practical ways to reduce capacity use](https://maktratech.com/#/post/practical-ways-to-reduce-capacity-use).
