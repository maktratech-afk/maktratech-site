---
title: Design a medallion platform for a retail company
tag: Interview
date: 2026-12-07
summary: A full design answer: sources, layers, tables, loads, security, cost and monitoring.
---

## The question

> Interview: "Design a data platform on Fabric for a retail company with stores, an online shop and a loyalty programme."

## What the interviewer wants to hear

That you can structure a big open question: requirements first, then layers, then operations. Say your assumptions out loud.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer, in six parts

**1. Ask first.** "How many stores and orders per day? How fresh must sales be? Who uses it? Any privacy rules for customer data?" If the interviewer will not say, state assumptions: "I will assume 500 stores, hourly sales, and a customer privacy rule."

**2. Sources.** Point of sale (stores), e-commerce database, loyalty system, ERP for products and stock, and file drops from suppliers.

**3. Layers.**
- **Bronze** (lakehouse): raw copies, append only, with `_ingested_at`, `_source_file` and `_run_id`. POS sales stream in through an Eventstream or hourly files.
- **Silver** (lakehouse): cleaned and typed. De-duplicated. Product and store master data conformed. Bad rows flagged, not deleted.
- **Gold** (warehouse): a star schema with `fact_sales`, `fact_inventory`, `fact_loyalty` and shared dimensions: date, product, store, customer.

**4. Loads.** A control table drives one pipeline for the database sources, with a watermark. File drops are loaded once each. Streaming data goes to an Eventhouse for live dashboards.

**5. Serving.** A **Direct Lake** semantic model on Gold, with certified endorsement. Reports for store managers with row-level security by store.

**6. Operations.** A master pipeline with retries and alerts. Dev, test and prod workspaces with a deployment pipeline. Capacity alerts. Data quality checks that fail the pipeline.

## A simple picture to draw

```text
POS, Online, Loyalty, ERP, Files
   -> Bronze (lakehouse)  raw
   -> Silver (lakehouse)  clean
   -> Gold   (warehouse)  star schema
   -> Semantic model (Direct Lake) -> Reports, data agent
```

## Things that show seniority

- **Privacy:** hash or mask customer details in Silver. Limit raw access with data access roles. Use sensitivity labels.
- **Cost:** start with a small capacity, pause non-prod at night, load incrementally.
- **Data quality:** checks at Silver (nulls, duplicates, reconciliation counts against the source).
- **Growth:** add a source by adding a row to the control table.

## Follow-up questions

??? How would you handle returns and cancelled orders?
Keep them as rows with a reversal flag in Silver. In Gold, keep them in the fact, and make measures that exclude or include them clearly.
???

??? How do you handle a store that sends a late file?
The pipeline loads each file once, and a late file is picked up in the next run. Reports show a "data as of" time.
???

## Mistakes to avoid

- Starting to draw boxes before asking about requirements.
- Naming tools without saying why.
- Forgetting security, monitoring and cost.

See also: [Medallion architecture in Fabric](https://maktratech.com/#/post/medallion-architecture-in-fabric) and the full bank project: [Project overview](https://maktratech.com/#/post/proj-00-overview).
