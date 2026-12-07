---
title: Tell me about a data incident you handled
tag: Interview
date: 2026-12-07
summary: Use the STAR method to tell your own story. Includes a fill-in template and an example outline.
---

## The question

> Interview: "Tell me about a time something went wrong with data in production, and what you did."

## What the interviewer wants to hear

A calm, honest story: what happened, how you found it, how you fixed it, and what you changed so it does not happen again. Ownership, not blame.

> Important: This must be **your own real story**. Interviewers ask follow-up questions, and a made-up story falls apart. Below is a template and a shape to fill. If you have no production incident yet, use a lab incident from a project (for example a load that failed or a wrong total you found) and say it was a lab.

## The STAR shape

| Part | What to say | Time |
|---|---|---|
| **S**ituation | The system, the users, the business effect | 15 seconds |
| **T**ask | What you were responsible for | 10 seconds |
| **A**ction | What you did, step by step, with your own choices | 60 seconds |
| **R**esult | The outcome, in numbers if possible, and what you changed | 20 seconds |

## Fill in this template

1. **Situation:** "On [day], the [report / pipeline] for [team] showed [wrong / missing] [what]. [Who] noticed it at [time]."
2. **Task:** "I was [the on-call engineer / owner of the pipeline]. I had to [find the cause, fix it, tell people]."
3. **Action:**
   - "First I **told the stakeholders** what I knew and when the next update would be."
   - "I checked [Monitor, row counts, the last change] and found [the cause]."
   - "I **fixed** it by [action] and **re-ran** [what]. I **checked** with [a reconciliation / a count]."
4. **Result:** "The numbers were correct again within [time]. Afterwards I added [a check, an alert, a runbook] so that [it would be caught earlier / not happen]."

## An example outline (a lab-style story, adapt it to yours)

- **Situation:** a daily load showed zero new rows for two days, and the report looked flat.
- **Task:** find out why and restore the data.
- **Action:** read the Copy activity output (rows read was zero), found the watermark had jumped far into the future after a bad manual test, reset it, re-ran the load, and compared counts with the source.
- **Result:** data caught up in an hour. Added an alert on zero rows and a check that the watermark cannot move ahead of the source maximum.

## Follow-up questions to prepare for

??? What would you do differently?
Have an answer: an earlier alert, a test, a safer manual process.
???

??? How did you communicate during the incident?
Early, short, and with the next update time. Not silence, and not blame.
???

??? How did you know it was fixed?
Name your check: reconciliation counts, a test query, the report matching the source.
???

## Mistakes to avoid

- Blaming a person or a team.
- Telling a story with no result and no lesson.
- Making up details you cannot defend.

See also: [A pipeline succeeds but the table is empty](https://maktratech.com/#/post/a-pipeline-succeeds-but-the-table-is-empty-where-do-you-look).
