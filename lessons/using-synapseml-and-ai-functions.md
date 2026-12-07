---
title: Using SynapseML and AI functions
tag: Fabric
date: 2026-12-07
summary: Add AI to your tables: summarise, translate or classify text with a few lines.
---

## Before you start

- A Fabric notebook.
- A paid Fabric capacity. AI features are not always available on trial capacities, so check the current rules.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

You have a table with a column of text, such as customer comments. You want a short summary, or a label like "happy" or "angry". **AI functions** in Fabric let you do this with one line of code, using a language model that Microsoft hosts for you. You do not need to set up keys.

**SynapseML** is an open library that brings many machine learning tools to Spark, such as text analysis, LightGBM models and calls to AI services at big scale.

## Steps: AI functions on a pandas table

1. Open the notebook. On some runtimes you must first install a small package. The current install lines are on the Microsoft Learn page "AI functions in Fabric". Copy them from there.

2. Run:

```python
import pandas as pd
import synapse.ml.aifunc as aifunc

df = pd.DataFrame({"comment": [
    "The app is fast and easy. I love it!",
    "I waited for two hours and nobody called me back."]})

df["summary"] = df["comment"].ai.summarize()
df["feeling"] = df["comment"].ai.classify("positive", "negative", "neutral")
df["in_spanish"] = df["comment"].ai.translate("spanish")
display(df)
```

Other helpers you may see: `ai.extract`, `ai.fix_grammar`, `ai.analyze_sentiment`, `ai.generate_response`. Names and install steps can change between runtimes, so check the current Microsoft Learn page "AI functions in Fabric".

## Rules before you use AI on real data

- **Do not send private data** (names, ID numbers, health data) unless your company has approved it.
- **Check the answers.** A language model can be wrong. Test on a sample first.
- **Mind the cost.** Each row is one call. A million rows uses a lot of capacity.
- Keep the **original text** next to the AI result, so a person can check it.

## Where SynapseML fits

Use SynapseML when you need machine learning on **big Spark tables**, for example scoring millions of rows with a trained LightGBM model, or calling Azure AI services at scale.

## Words you will hear

| Word | Simple meaning |
|---|---|
| AI function | A one-line helper that calls a language model on a column. |
| SynapseML | A Spark library for machine learning and AI services. |
| Classify | Put each text into one of your labels. |

## Check yourself

Try to answer first. Then open the answer.

??? What does ai.summarize() do?
It makes a short summary of each text value in the column.
???

??? Name one risk of AI results.
They can be wrong, so test on a sample and keep the original text.
???

??? Why be careful with huge tables?
Each row is a call, so cost and capacity use grow fast.
???
