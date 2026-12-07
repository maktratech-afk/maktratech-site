---
title: Choosing Import, DirectQuery or Direct Lake
tag: Fabric
date: 2026-12-07
summary: A simple table and four questions to pick the right storage mode.
---

## Before you start

- Read "Direct Lake explained".

## The three modes side by side

| | Import | DirectQuery | Direct Lake |
|---|---|---|---|
| Where is the data? | Copied into the model | Stays in the source | Stays in OneLake as Delta |
| Speed of visuals | Very fast | Depends on the source | Fast |
| Freshness | As fresh as your last refresh | Live | Fresh after reframing |
| Refresh needed? | Yes | No | A quick reframe |
| Data size | Limited by model size | Very large OK | Large, within capacity guardrails |
| DAX and modelling features | All | Some limits | Most, with some limits |
| Works with | Almost any source | Sources that support it | Delta tables in Fabric |

## Four questions to decide

1. **Is the data already in Fabric as Delta tables?** If yes, start with **Direct Lake**.
2. **Is the data small, and not in Fabric?** Use **Import**. It is simple and fast.
3. **Must you see a live source with no copy, and it is not in Fabric?** Use **DirectQuery**, and make sure the source is fast.
4. **Do you need a feature that Direct Lake does not support yet?** Use **Import** for that model.

## Composite models

You can mix modes in one model. For example, a big fact table in Direct Lake and a small Excel list in Import. This is called a **composite model**. Use it when you really need it, not by habit.

## Common mistakes

- Choosing DirectQuery "to be live" when the report only needs a daily refresh. Import is faster and cheaper.
- Choosing Import for a huge table, then fighting refresh time and size limits.
- Moving to Direct Lake without fixing small files and star schema first.

## Interview line

"For Fabric Gold data I choose Direct Lake: it gives Import-like speed with no copy and no scheduled refresh. I use Import for small non-Fabric sources and DirectQuery only when I need live data from a fast source."

## Words you will hear

| Word | Simple meaning |
|---|---|
| Composite model | A model that mixes storage modes. |
| Guardrails | Size limits that depend on your capacity. |

## Check yourself

Try to answer first. Then open the answer.

??? Data is in Fabric as Delta. Which mode first?
Direct Lake.
???

??? Why is Import often better than DirectQuery?
The data is inside the model, so visuals are fast and the source is not hit every time.
???

??? What is a composite model?
One model that mixes more than one storage mode.
???
