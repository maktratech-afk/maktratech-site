---
title: Drill-through, bookmarks and tooltips
tag: Power BI
date: 2026-12-07
summary: Let readers explore: click to a detail page, save views, and see more on hover.
---

## Before you start

- A report with at least two pages.

## The idea in plain words

A summary page gives the big picture. Readers then want to ask "why?". These three features let them dig in without clutter.

## Drill-through: a detail page for one item

1. Add a new page. Name it `Customer detail`.
2. Drag `dim_customer[name]` into the **Drill through** area (in the **Visualizations** pane, **Build visual**, bottom).
3. Add visuals: sales by month for that customer, a table of recent orders.
4. On the summary page, **right-click** a customer in a chart. Choose **Drill through, Customer detail**.
5. A **Back** button shows up on the detail page. Keep it.

## Bookmarks: save a view

1. Set up the page the way you want: filters, slicers, hidden visuals.
2. Open **View, Bookmarks**. Click **Add**. Name it, for example `Singapore only`.
3. Insert a **button**: **Insert, Buttons, Blank**. In **Action** choose **Bookmark** and pick the bookmark.
4. Repeat for a second view. Now the buttons switch views.

Useful for: toggling between a chart and a table, or between two metrics.

## Tooltips: a mini chart on hover

1. Add a new page. In **Format page**, turn on **Allow use as tooltip**, and set page size to **Tooltip**.
2. Add a small chart, like a monthly trend, on the page.
3. Go to the main chart. In **Format visual, General, Tooltips**, choose **Type: Report page** and pick your tooltip page.
4. Hover over the chart. The small chart shows up.

## Other ways to explore

- **Drill down**: go from year to quarter to month in the same chart.
- **Field parameters**: let the reader choose the measure shown in a visual.
- **Q&A visual**: type a question in plain English.

## Good habits

- Tell readers it exists: add a small hint "Right-click a customer to see details".
- Do not hide important facts only in tooltips. People on phones cannot hover.
- Test every button.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Drill-through | Jump to a detail page for the item you picked. |
| Bookmark | A saved state of a page. |
| Tooltip | A small view that shows when you hover. |

## Check yourself

Try to answer first. Then open the answer.

??? How do you start a drill-through?
Right-click an item in a visual and choose Drill through.
???

??? What does a bookmark save?
The state of the page: filters, slicers and visible visuals.
???

??? Why not put key facts only in tooltips?
Phone users cannot hover.
???
