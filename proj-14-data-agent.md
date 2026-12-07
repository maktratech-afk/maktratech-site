---
title: Gold 4: the data agent, reference tables and common errors
tag: Project
date: 2026-12-07
summary: Add a Fabric data agent over your platform, then use the Gold reference tables and the common-errors list.
---

## Prerequisites

Do not skip this list. Each item must be true before you start the steps below.

- Gold 1 and Gold 2 done: `wh_gold` and `sm_bank_gold` exist
- Gold 3 done: `eh_bank_realtime` exists (the agent uses all three sources)
- Fabric Copilot and data agent features enabled for your tenant (see Common errors at the end if the item is missing)

## Part 5: The data agent

### Step 20: What a data agent is

"We have built Bronze, Silver, Gold, a semantic model and a report. Every one of them assumes somebody knows what they want and can find it. A data agent removes even that. A branch manager types ‘which branches had the most declined card payments last week’ and gets an answer. Behind it, the agent reads the schema, writes the query itself, runs it, and explains the result."

| Source | Translator | Our item |
|---|---|---|
| Warehouse or lakehouse | Natural language to SQL | `wh_gold` |
| Power BI semantic model | Natural language to DAX | `sm_bank_gold` |
| KQL database | Natural language to KQL | `eh_bank_realtime` |

**Why this is a good finale.** One agent holds up to five sources, so it can have the Warehouse, the semantic model and the Eventhouse at once. Ask about last month’s loan book and it queries Gold. Ask what is happening with card declines right now and it queries the Eventhouse. Batch and real-time behind one question box.

**Two things that matter for a bank.** It only generates read queries, never create, update or delete. And it runs as the user, under their Entra ID and their permissions, so row-level security still applies and a branch manager still sees only their branch.

No Azure OpenAI key is needed. Fabric uses a Microsoft-managed Assistant and handles the authentication.

**The point to make about the whole week.** "An agent writing SQL against Bronze would get wrong answers: duplicate rows, text dates, fifteen spellings of one category. Against Gold, with clean names and defined relationships, it has a fair chance. Good data modelling is what makes AI on data work."

### Step 21: Create the agent

- In ws-bank-dev, select **New item**. On the **All items**  tab, search for **Fabric data agent**.
- Name it agt_bank_analytics and select **Create**. The OneLake catalog opens so you can add sources.

- Add the sources one at a time, each with its own **Add**: wh_gold, then sm_bank_gold, then eh_bank_realtime.
- Narrow the tables. For the Warehouse select only the six dimensions and four facts, leaving out br_account_customer and dim_account. For the Eventhouse select only card_auth_raw.

```text
Ask a question, for example "How many transactions were there by region last month?"
```

Narrowing the tables is what keeps the answers accurate, because the agent focuses on what is relevant. A bridge table in particular confuses a language model, and most questions do not need it.

**Open the query it generated.** "Look at the SQL it wrote. It joined the fact to the branch dimension on branch_sk, because our column names told it how. If these tables were called t1 and t2, it would have guessed and been wrong."

**One requirement to check:** tenant settings for cross-geo processing and storing for AI must be enabled, and every source must be in the same region as the agent’s capacity.

## Reference

### The files supplied with this lab

| File | What it is |
|---|---|
| `Gold_Layer_Build.sql` | Builds the whole star schema in one run. Every statement commented. Run it in wh_gold |
| `PowerBI_Report_Build.md` | 20 DAX measures and four report pages, visual by visual |
| `Realtime_KQL_Queries.kql` | KQL for the card stream: health checks, fraud rules, dashboard tiles, the Gold summary |
| `card_auth_simulator.py` | Sends card authorisations into the Eventstream |
| `Gold_Schema_Diagram.png` | The galaxy schema, for printing or putting on screen |

### The 12 Gold tables

| Table | Kind | Notes |
|---|---|---|
| `dim_date` | Dimension | 1,827 days. date_sk is 20260615, readable on purpose |
| `dim_customer` | Dimension, SCD2 | One row per customer per segment period |
| `dim_branch` | Dimension | 50 branches |
| `dim_product` | Dimension | 25 products |
| `dim_merchant` | Dimension | Category folded in from a second Silver table |
| `dim_account` | Dimension | Stores product_sk and branch_sk, not the IDs |
| `br_account_customer` | Bridge | `allocation_factor stops joint balances doubling` |
| `fct_transaction` | Fact, transactional | About 1,023,735 rows. signed_amount, is_countable |
| `fct_loan` | Fact, accumulating | Three date keys: applied, disbursed, matures |
| `fct_complaint` | Fact, transactional | Joins on customer_number, because the CRM is a partner |
| `fct_bureau_score` | Fact, periodic snapshot | One row per customer per month |
| `fct_account_balance` | Fact, periodic snapshot | Calculated, because no source sends a month-end balance |

### Common errors

Every one of these came up while building this lab.

| Error | Cause | Fix |
|---|---|---|
| `An expression of non-boolean type specified near GROUP` | A bare boolean column in a WHERE clause. Spark SQL allows it, T-SQL does not. | Write WHERE t.is_countable = 1. |
| `The query references an object that is not supported in distributed processing mode` | `sys.columns used in a FROM clause to generate rows.` | A Fabric Warehouse runs distributed. Build from a real table, or in a notebook. |
| A Gold table is created but empty | Only part of the editor was selected when you hit Run. | Click once so nothing is highlighted, then run the INSERT on its own. |
| Eventstream source menu shows only Delete | You are in the edit canvas. | Publish, then switch to Live view. The Details pane appears at the bottom of the screen. |
| `ModuleNotFoundError: No module named azure.eventhub` | The kernel restarted after the install, or cell 2 ran first. | Run %pip install azure-eventhub again, wait for the restart, then run the code. |
| `TooManyRequestsForCapacity, HTTP 430` | The trial capacity ran out of Spark cores. Idle sessions still hold them. | In Monitor, cancel sessions that are not needed. Run one notebook at a time. |
| `cannot compare values of types string and datetime` | `event_ts was ingested as a string.` | Wrap it in todatetime(), or fix the schema at ingestion. |
| Semantic model has no Publish button | Nothing to publish. It was created in the workspace. | It is already live. Use New report, or share the item. |
| A Power BI measure returns blank everywhere | It is stored in the wrong table. | Delete it and recreate it in the table it belongs to. |
| Months sort alphabetically in a visual | `month_name has no sort column.` | Select it and set Sort by column to month_no. |

### What to say at the end of the course

"Four questions, four layers.

| Layer | Question |
|---|---|
| Bronze | What did the source send us? |
| Silver | What is actually true? |
| Gold | What does the business want to see? |
| Serving | How does someone who has never met us get the right answer? |

"We never invented a number. We removed copies, gave every value a type, spelled every code one way, opened the JSON, kept the history, marked what was wrong, then reshaped it so a question takes one join instead of four."

"The report took an hour, and it took an hour because everything underneath it was already right. A report built straight on the source system would take the same hour and be wrong in ways nobody would notice for six months."
