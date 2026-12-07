---
title: Variable libraries
tag: Fabric
date: 2026-12-07
summary: Keep settings such as server names and table names in one place, with one value per stage.
---

## Before you start

- A deployment pipeline or at least two workspaces (see "Deployment pipelines").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Your pipeline reads from `sqlserver-test` in test and `sqlserver-prod` in prod. You do not want two copies of the pipeline. A **variable library** is an item that holds **named settings** (variables). Each variable has a **default value** and extra **value sets**, for example one per stage. Items read the variable by name.

## Steps: make a library

1. In your workspace click **+ New item**, then **Variable library**. Name it `vl_settings`.
2. Click **+ New variable**.
3. Name: `source_server`. Type: String. Default value: `sqlserver-dev`.
4. Add another: `bronze_lakehouse_name`, String, `lh_bronze`.
5. Click **+ Add value set**. Name it `test`. Set `source_server` to `sqlserver-test`.
6. Add another value set `prod` with `sqlserver-prod`.
7. Click **Save**.

## Steps: choose the active value set per workspace

1. Open the **deployment pipeline**.
2. For the Test stage, open the variable library settings and choose the value set `test`. For Production choose `prod`.
3. Deploy. The same pipeline now reads the right server in each stage.

## Steps: use a variable in a pipeline

1. In the pipeline, click an empty area and open the **Library variables** tab.
2. Click **+ New**, pick the library `vl_settings` and the variable `source_server`.
3. In an activity, choose **Add dynamic content** and select the library variable.

(The exact screens can change. Notebooks can also read library variables with notebookutils. Check Microsoft Learn for the current way.)

## What to put in a library

- Server and database names, storage paths
- Lakehouse and workspace names
- Feature switches, like `run_full_reload = false`
- Number of days to keep data

## What not to put in it

- **Passwords and keys.** Use Key Vault and connections.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Variable library | An item that holds named settings with values per stage. |
| Value set | One set of values, like for test or prod. |
| Default value | The value used when no other set is chosen. |

## Check yourself

Try to answer first. Then open the answer.

??? What problem do variable libraries solve?
The same pipeline or notebook needs different settings in dev, test and prod.
???

??? What is a value set?
A set of variable values for one environment.
???

??? Should you keep passwords in a variable library?
No. Use Key Vault and connections.
???
