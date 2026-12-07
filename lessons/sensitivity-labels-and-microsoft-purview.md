---
title: Sensitivity labels and Microsoft Purview
tag: Fabric
date: 2026-12-07
summary: Mark data as Public, Internal or Confidential, and let the label travel with it.
---

## Before you start

- A Microsoft 365 account.
- Labels are made by your company in Microsoft Purview. An admin must publish them to you.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A **sensitivity label** is a tag like **Public**, **General**, **Confidential** or **Highly Confidential**. It tells everyone how careful to be. In Fabric and Power BI the label can **follow the data**: if you export a report to Excel, the Excel file gets the label too.

**Microsoft Purview** is the Microsoft service where your company builds labels and rules, and where compliance teams look across all their data.

## Steps: label an item

1. In the workspace, click **...** next to a semantic model or report, then **Settings**.
2. Find **Sensitivity label**.
3. Pick the label from the drop-down. Click **Save**.

## What labels can do

| Feature | Meaning |
|---|---|
| **Label inheritance** | A report built on a labelled model can take the same label |
| **Protection on export** | Excel or PDF files made from the report keep the label and rules |
| **Mandatory labelling** | Admins can require every item to have a label |
| **Downstream labelling** | A label on a lakehouse can pass on to items that read from it (where supported) |

## What Purview adds

- A map of your data across many systems (the **Data Map** and the **Unified Catalog**).
- **Data loss prevention (DLP)** rules, for example "do not send reports with card numbers outside the company".
- **Audit logs**: who opened or changed what.
- **Fabric Purview hub**: a page in Fabric that shows how many items are labelled.

## Good habits

- Label **at the source** (lakehouse, warehouse), so the label spreads.
- Keep the label list **short** (four or five). Long lists confuse people.
- Teach people the difference between **Internal** and **Confidential** with real examples.
- Remember: a label does **not** hide data by itself. It tags and protects. Use RLS, roles and permissions to control who sees what.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Sensitivity label | A tag that shows how private the data is. |
| Purview | Microsoft service for data governance and compliance. |
| DLP | Data loss prevention: rules that stop data leaving the company. |
| Inheritance | A new item takes the label of the item it came from. |

## Check yourself

Try to answer first. Then open the answer.

??? What is a sensitivity label?
A tag such as Confidential that shows how careful people must be with the data.
???

??? Does a label stop people from seeing data?
Not by itself. It tags and protects. Access is controlled by permissions and security.
???

??? What does label inheritance do?
Items built from a labelled item can take the same label.
???
