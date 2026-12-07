---
title: A pipeline succeeds but the table is empty: where do you look?
tag: Interview
date: 2026-12-07
summary: A calm checklist, in order, for the most common troubleshooting question.
---

## The question

> Interview: "The pipeline shows green and succeeded, but the destination table has no rows. Where do you look?"

## What the interviewer wants to hear

A calm and ordered way of checking. Interviewers like people who say "I check A, then B" and not those who guess.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"Green only means no activity crashed. It does not mean rows moved. I follow the data from the end to the start. **One:** open the Copy activity output and read **rows read** and **rows written**. If rows read is zero, the source query returned nothing. **Two:** check the **watermark or filter**. A watermark that is too high, or a wrong date, gives zero rows. **Three:** check the **destination**. Was it the right lakehouse, schema and table name? Did I write to Files and not Tables? **Four:** check the **write mode**. If it is overwrite and the source was empty, I may have wiped a good table. **Five:** check if I am just **looking too early**: the SQL endpoint can take a short time to see new tables."

## The checklist

1. **Monitor** page: open the run, read rows read and rows written for each Copy.
2. **Source query:** run it by hand. Does it return rows?
3. **Parameters and watermark:** print the values the run used.
4. **Destination:** correct workspace, lakehouse, schema and table. Tables folder, not Files.
5. **Write mode:** overwrite vs append. Did an empty source overwrite the table?
6. **Permissions:** a missing right can lead to empty reads in some cases.
7. **SQL endpoint delay:** refresh the endpoint metadata and try again.
8. **Time zone:** a date filter in UTC vs local time can cut all rows.

## How to prevent it

- Add a **check activity** after the copy: if rows written is zero, fail the pipeline or send an alert.
- Log the row counts in a table.
- Never overwrite a good table when the source returned zero rows, unless you intend to.

## Follow-up questions

??? What is the first thing you look at?
The Copy activity output: rows read and rows written. It tells which side is empty.
???

??? How would you make the pipeline fail when no rows are loaded?
Add an If Condition on `rowsCopied` equal to zero, and then use a Fail activity or send an alert.
???

## Mistakes to avoid

- Saying "I would rerun it". That does not find the cause.
- Checking the report first. Start at the data.

See also: [Triggers, scheduling and monitoring](https://maktratech.com/#/post/triggers-scheduling-and-monitoring) and [The SQL analytics endpoint](https://maktratech.com/#/post/the-sql-analytics-endpoint).
