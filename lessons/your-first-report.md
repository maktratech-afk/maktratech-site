---
title: Your first report
tag: Power BI
date: 2026-12-07
summary: Load a small file and make a bar chart, a card and a slicer in about ten minutes.
---

## Before you start

- Power BI Desktop installed.
- A small CSV file. Any file with a text column and a number column will do, for example sales by city.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A report is pages with **visuals**: charts, cards and tables. You pick a column, drag it onto the page, and Power BI draws the chart.

## Steps: load your data

1. Open **Power BI Desktop**.
2. On the **Home** tab click **Get data**, then **Text/CSV**.
3. Pick your CSV file. Click **Open**.
4. A preview appears. If it looks right, click **Load**.
5. On the right, in the **Data** panel, you now see your table and its columns.

## Steps: make a bar chart

1. Click an empty spot on the page.
2. In the **Visualizations** panel click the **Clustered column chart** icon.
3. In the **Data** panel, drag a text column (like `city`) to **X-axis**.
4. Drag a number column (like `amount`) to **Y-axis**. It turns into a sum.

## Steps: make a card

1. Click an empty spot.
2. Click the **Card** icon.
3. Drag the number column onto it. The card shows the total.

## Steps: make a slicer

1. Click an empty spot.
2. Click the **Slicer** icon.
3. Drag a text column (like `city`) into it.
4. Click one city in the slicer. The chart and card change. This is called **filtering**.

## Save and share

1. Press **Ctrl + S** and save as `my-first-report.pbix`.
2. To share, click **Publish** on the Home tab and pick a workspace.

## Make it easy to read

- One idea per page.
- Give each chart a clear title.
- Do not use more than three or four colours.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Visual | One chart, card or table on a page. |
| Slicer | A filter box on the page. |
| Card | A visual that shows one big number. |
| .pbix | The Power BI Desktop file type. |

## Where you use this in the projects

- [Power BI build](https://maktratech.com/#/post/proj-12-powerbi-build) does this with real bank data.

## Check yourself

Try to answer first. Then open the answer.

??? How do you make a bar chart?
Click the column chart icon, drag a text column to the X-axis and a number column to the Y-axis.
???

??? What does a slicer do?
It filters the other visuals on the page.
???
