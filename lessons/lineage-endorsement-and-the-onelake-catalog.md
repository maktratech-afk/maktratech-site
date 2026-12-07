---
title: Lineage, endorsement and the OneLake catalog
tag: Fabric
date: 2026-12-07
summary: Find trusted data, see where it comes from, and mark what is certified.
---

## Before you start

- A workspace with a few connected items.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

In a big company nobody knows every table. Three Fabric features help people find and trust data.

| Feature | Question it answers |
|---|---|
| **OneLake catalog** | Where is the data I need? |
| **Lineage** | Where did this data come from, and what will break if I change it? |
| **Endorsement** | Can I trust this item? |

## Steps: use the OneLake catalog

1. In the left menu click **OneLake**.
2. Use the search box and the filters (type, workspace, owner, endorsement).
3. Click an item to see its description, owner and details.
4. Some versions have an **Explore** tab (find data) and a **Govern** tab (see label and endorsement coverage).

## Steps: see lineage

1. Open the workspace.
2. Switch the view from **List** to **Lineage** (the toggle at the top right).
3. You see boxes and arrows: source, lakehouse, notebook, warehouse, semantic model, report.
4. Click an item to see details. Use **Show impact** (or the impact analysis option) on a table to see which reports use it.

Use lineage **before** you rename a column or delete a table.

## Steps: endorse an item

1. Click **...** next to a semantic model, then **Settings**.
2. Open **Endorsement**.
3. Choose:
   - **Promoted**: the owner says it is ready to use.
   - **Certified**: a person your admins trust has checked it. Only allowed people can pick this.
   - **Master data**: the single official source (for lakehouses, warehouses and similar).
4. Add a short description. Click **Apply**.

## Good habits

- Give every Gold item a **description** and an **owner**.
- Certify only items you really review: correct, up to date, secured.
- Tell people: "Use only certified models for company reporting."

## Words you will hear

| Word | Simple meaning |
|---|---|
| Lineage | The path data takes from source to report. |
| Endorsement | A badge that says an item is trusted. |
| Certified | Checked by an approved reviewer. |
| Impact analysis | Seeing which items depend on this one. |

## Where you use this in the projects

- [Gold model and report](https://maktratech.com/#/post/proj-11-gold-model-report) is the item you would certify.

## Check yourself

Try to answer first. Then open the answer.

??? What does lineage help you see?
Where data comes from and which items depend on it.
???

??? What is the difference between Promoted and Certified?
Promoted is set by the owner. Certified is approved by a person your admins allow.
???

??? When should you check lineage?
Before renaming a column or deleting a table.
???
