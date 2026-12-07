---
title: Common exam traps
tag: Fabric
date: 2026-12-07
summary: Mistakes that cost marks in Fabric exams, and how to avoid them.
---

![Exam traps](img/h-exam-traps.png)

## Before you start

- Read at least one of the study maps (DP-700 or DP-600).

## Trap 1: "least effort" and "minimum cost"

The question asks for the **simplest** answer. Do not pick a complex notebook when a built-in setting or a Copy activity solves it.

## Trap 2: the wrong tool for the job

| If the question says... | Think... |
|---|---|
| Low-code, business user, Power Query | **Dataflow Gen2** |
| Large data, custom logic, Python | **Notebook (Spark)** |
| Move data from many sources, schedule it | **Data pipeline** |
| Live events, second-by-second | **Eventstream, Eventhouse, KQL** |
| T-SQL, stored procedures, full write | **Warehouse** |
| Read files plus SQL read-only | **Lakehouse with SQL endpoint** |
| Do not copy data | **Shortcut** or **Mirroring** |

## Trap 3: security level

Read the exact need: *hide a column* (CLS), *hide rows* (RLS), *hide a whole table in a model* (OLS), *limit folders in a lakehouse* (data access roles), *tag the data* (sensitivity label). They are not the same.

## Trap 4: storage modes

If the data is already **Delta in OneLake** and the question wants speed and freshness, the answer is usually **Direct Lake**. If it needs a feature Direct Lake lacks, think **Import**.

## Trap 5: the SQL endpoint is read only

Questions that ask to update lakehouse data with T-SQL are a trap. You need Spark, or a warehouse.

## Trap 6: keys in a warehouse are not enforced

Do not assume a primary key blocks duplicates.

## Trap 7: capacity and licence words

Know the difference between **capacity**, **licence** and **workspace role**. A user can have a role and still be unable to use a feature without the right licence or capacity.

## Trap 8: old names

Names changed over time (for example, "dataset" is now **semantic model**). If you study from old videos, update the names.

## Trap 9: reading too fast

Underline the **verbs and limits**: "must", "only", "without code", "near real time", "least privilege".

## Trap 10: ignoring the case study details

Case study answers depend on a small fact in the story, like "the data is already in ADLS" or "users have only Pro licences". Go back and look.

## After the exam

Write down the topics you found hard, even if you passed. They are the best topics for the next interview.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Least privilege | Give only the access that is needed. |
| Distractor | A wrong answer that looks right. |

## Check yourself

Try to answer first. Then open the answer.

??? A question asks to update a lakehouse table using T-SQL. What is the trap?
The SQL analytics endpoint is read only. You need Spark or a warehouse.
???

??? What is the usual answer for fast, fresh Power BI on Delta data in OneLake?
Direct Lake.
???

??? Why do old videos cause mistakes?
Names change, for example dataset is now semantic model.
???
