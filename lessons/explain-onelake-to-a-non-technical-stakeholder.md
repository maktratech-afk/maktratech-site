---
title: Explain OneLake to a non-technical stakeholder
tag: Interview
date: 2026-12-07
summary: A one-minute plain-English answer with an easy picture, plus follow-up questions.
---

## The question

> Interview: "Explain OneLake to someone who does not work in data."

## What the interviewer wants to hear

That you can explain a technical idea with a simple picture, without jargon, and tie it to a business benefit (less copying, less cost, one version of the truth).

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer (about one minute)

"Think of the shared drive in your office. Before, every team kept its own copy of the sales file on its own computer. Marketing had one, Finance had one, and they never matched. OneLake is **one shared drive for all company data**. Every tool in Fabric, like reports, data pipelines and notebooks, reads the **same single copy**. So nobody makes extra copies, the numbers agree, and we pay to store the data once. When a team needs data that lives in another system, like Amazon S3, we do not move it. We add a **shortcut**, like a link on your desktop, and it looks like it is in the same drive."

## The three points to remember

1. **One place** for all the data.
2. **One copy**, used by every tool.
3. **Shortcuts** let you use data from other places without copying.

## If they ask more

??? Is it really only one copy?
Inside Fabric, yes. Tables are stored once as open Delta files. Pipelines, SQL, Spark and Power BI read those same files. Of course, if people export to Excel, those copies are outside OneLake.
???

??? What is a shortcut in simple words?
A pointer to data stored somewhere else. You can read it as if it were local, but nothing is copied.
???

??? What does it save the business?
Storage cost, the time spent copying data, and the arguments about which version of a number is right.
???

??? Does one drive mean everyone can see everything?
No. Access is controlled by workspace roles, item permissions, and finer rules like row-level security.
???

## Mistakes to avoid

- Using words like "Delta Parquet" or "ADLS Gen2" with a non-technical person.
- Saying "it is like Microsoft OneDrive" and stopping. Add the benefit.
- Forgetting security. Someone will always ask "can everybody see it?"

## Practise

Explain it to a friend in 30 seconds. If they say "ah, a shared drive", you got it right.

See also: [OneLake: one copy of your data](https://maktratech.com/#/post/onelake-one-copy-of-your-data) and [Shortcuts](https://maktratech.com/#/post/shortcuts).
