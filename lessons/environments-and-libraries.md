---
title: Environments and libraries
tag: Fabric
date: 2026-12-07
summary: Install Python packages and settings once, and share them with every notebook.
---

## Before you start

- A workspace and a notebook.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Sometimes your code needs a package that is not installed, like `great_expectations` or a company library. You have two ways to add it.

| Way | How | Good for |
|---|---|---|
| **Inline** | `%pip install` in a notebook cell | Quick tests, one notebook |
| **Environment** | An item where you list packages and Spark settings | Shared work, schedules, teams |

## Steps: the quick way

In the first cell of a notebook run:

```python
%pip install great-expectations
```

It works for this session only. Next time you must run it again.

## Steps: make an Environment

1. In your workspace click **+ New item**, then **Environment**. Name it `env_data_eng`.
2. Open **Libraries**, then **Public libraries**.
3. Click **Add from PyPI**, type the package name and a version, for example `great-expectations==1.0.0`. (Pinning a version keeps your jobs steady.)
4. For your own package, use **Custom libraries** and upload a `.whl` file.
5. Open **Spark compute** if you want to set the pool or properties.
6. Click **Save**, then **Publish**. Wait until publish finishes (it can take a few minutes).

## Steps: use the Environment

1. Open a notebook.
2. In the top ribbon, find the **Environment** drop-down.
3. Choose `env_data_eng`.
4. Run your notebook.

To make it the default for everything, open **Workspace settings, Data Engineering/Science, Environment**, and set it there.

## Good habits

- **Pin versions.** An update from the internet should not break tomorrow's job.
- Keep a **dev** environment and a **prod** environment.
- Keep the list small. Each library makes sessions a bit slower to start.

## Words you will hear

| Word | Simple meaning |
|---|---|
| PyPI | The public store of Python packages. |
| Wheel (.whl) | A packaged Python library file. |
| Pin | Fix an exact version number. |
| Publish | Make your environment changes active. |

## Check yourself

Try to answer first. Then open the answer.

??? How long does %pip install last?
Only for the current session.
???

??? Why pin library versions?
So an update does not break your jobs by surprise.
???

??? Where do you pick an Environment for a notebook?
The Environment drop-down in the notebook ribbon.
???
