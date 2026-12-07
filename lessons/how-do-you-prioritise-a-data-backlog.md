---
title: How do you prioritise a data backlog?
tag: Interview
date: 2026-12-07
summary: A simple scoring method, how to say no politely, and how to keep trust.
---

## The question

> Interview: "You have 40 requests from different teams and capacity for 5. How do you decide?"

## What the interviewer wants to hear

A fair, visible method. You consider value, effort and risk. You communicate clearly and you protect the foundations (quality, security, monitoring).

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I make the choice **visible and fair**. I collect every request in one list with the same few fields: who asked, what problem, what value, how big, and a deadline if any. Then I score each one on **value** and **effort**, and add **risk** items like compliance and broken pipelines that always come first. I review the top of the list with the business owners, so the ranking is agreed, not my opinion. I also keep about **20 percent** of the time for fixing things and platform work, or the system will break. For the ones that do not make it, I say **not now**, give a date to look again, and explain why. Then I publish the plan, so people see where they are in the queue."

## A simple scoring table

Score 1 to 5 for each column:

| Request | Value (benefit) | Urgency | Effort (5 = small) | Risk if ignored | Total |
|---|---|---|---|---|---|
| Fix broken sales feed | 5 | 5 | 4 | 5 | 19 |
| New marketing dashboard | 3 | 2 | 3 | 1 | 9 |

Sort by total. Check the top with your managers. Adjust with judgement, but explain why.

## Steps

1. One intake form and one list. No requests by hidden chat.
2. Ask: "what decision will this help you make, and how often?"
3. Score together. Mark dependencies (one table feeds three requests).
4. Decide the sprint. Keep 20 percent for operations.
5. Share the plan and review it every two weeks.

## Follow-up questions

??? What do you do when a senior person pushes their request to the top?
Show the scoring and the trade-off: "To do this we must delay X and Y. Is that your decision?" Make the cost visible.
???

??? How do you say no?
Say it early, give a reason, offer a smaller option or a later date.
???

??? What always goes first?
Security and compliance issues, and anything broken that people already rely on.
???

## Mistakes to avoid

- Taking requests in the order of who shouts loudest.
- Ignoring platform work until it breaks.
- Saying yes to everything.

See also: [Practical ways to reduce capacity use](https://maktratech.com/#/post/practical-ways-to-reduce-capacity-use) for the cost side of a backlog.
