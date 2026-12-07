---
title: Design an incremental load from a source with no change tracking
tag: Interview
date: 2026-12-07
summary: What to do when there is no modified date, no CDC and no trigger.
---

## The question

> Interview: "A source table has no modified date and no CDC. It has 200 million rows. How do you load it every day?"

## What the interviewer wants to hear

That you think in options and trade-offs: use any partial clue first, then compare, and always plan for deletes.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"First I look for **any clue**: an ever-growing ID, a date column that is part of the business (like order date), or a partition. If rows are only added, I use an ID watermark. If there is nothing, I use a **compare approach**. I read the source in **chunks**, such as by key range or by date, make a **hash** of each row, and compare it with the hash stored in my table. I MERGE only the rows that are new or changed. For **deletes**, I compare the full list of keys, because a missing key means a delete. If the source team allows, I ask them to add a modified column or enable CDC, because that is cheaper in the long run."

## The options, from simple to heavy

| Option | How | Catch |
|---|---|---|
| ID watermark | Load rows with ID above the last loaded ID | Misses updates and deletes |
| Date window | Reload the last N days every run | Misses old changes |
| Hash compare | Hash each row, MERGE where hash differs | Needs a full read of the source |
| Full load plus MERGE | Copy all, then MERGE into target | Heavy, but simple and safe |
| Ask the source | Add a modified column, or turn on CDC | Needs the source owner |

## Steps for hash compare

1. Read the source in chunks (for example by key range).
2. Add a `row_hash` column, for example `sha2(concat_ws('|', col1, col2, col3), 256)`.
3. MERGE into the target on the key. Update when the hash is different. Insert when the key is new.
4. After the loop, find keys in the target that are **not** in the source and mark them as deleted (soft delete).
5. Log counts: inserted, updated, deleted.

## Follow-up questions

??? How do you catch deletes?
Compare the full set of keys in the source with the target. Keys that are gone are deleted. Mark them with a flag, not a hard delete, so history is safe.
???

??? Why a soft delete?
You keep history, you can fix mistakes, and reports can choose to ignore deleted rows.
???

??? How do you make the load safe to run twice?
Use MERGE on the key, so a re-run gives the same result and does not make duplicates.
???

## Mistakes to avoid

- Jumping to "full load every night" without asking about the size and the window.
- Forgetting deletes.
- Hashing columns that always change, like a load timestamp.

See also: [Incremental loading patterns](https://maktratech.com/#/post/incremental-loading-patterns).
