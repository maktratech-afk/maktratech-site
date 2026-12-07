---
title: Paginated reports
tag: Power BI
date: 2026-12-07
summary: Pixel-perfect printable reports: invoices, statements, and long tables.
---

## Before you start

- A Power BI workspace on a Fabric or Premium capacity (paginated reports need one).
- Power BI Report Builder (free download).

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A normal Power BI report is **interactive** and fits on a screen. A **paginated report** is made for **paper and PDF**: it has an exact page size, headers and footers, and a table that continues over many pages. Think invoices, bank statements, and monthly packs for the board.

| | Normal report | Paginated report |
|---|---|---|
| Made in | Power BI Desktop | Power BI Report Builder |
| Best for | Exploring on screen | Printing and PDF |
| Page | One screen | Fixed pages, as many as needed |
| Rows | Summaries | Every row, thousands |

## Steps: make a simple one

1. Install **Power BI Report Builder** and open it.
2. Click **Table or Matrix Wizard**.
3. **Choose a dataset.** Click **New**, then **Data source**. Choose **Microsoft Power BI semantic models**, sign in and pick your published model.
4. Drag fields into the **Row groups** and **Values**. Choose a layout. Click **Finish**.
5. Press **Run** to preview.
6. In the header, add a title with **Insert, Text box**. In the footer add `Page [&PageNumber] of [&TotalPages]`.
7. Click **File, Publish** and choose a workspace.

## Add a parameter

1. In the **Report Data** pane, right-click **Parameters**, then **Add Parameter**. Name it `Country`.
2. Link it to the dataset query as a filter.
3. When people open the report, they choose the country first.

## Export

Readers click **Export** and choose PDF, Word, Excel or PowerPoint.

## When to choose it

- You need **exact layout** and page breaks.
- You need the **full list of rows**.
- The output is a document that is **sent or printed**.

If the reader just wants to explore, use a normal report.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Paginated | Split into fixed pages, good for print. |
| Report Builder | The free tool to make paginated reports. |
| Parameter | A choice the reader makes before the report runs. |

## Check yourself

Try to answer first. Then open the answer.

??? What are paginated reports best for?
Printable and PDF documents like invoices and statements.
???

??? Which tool builds them?
Power BI Report Builder.
???

??? Can readers export to PDF?
Yes, from the Export option.
???
