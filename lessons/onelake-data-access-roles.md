---
title: OneLake data access roles
tag: Fabric
date: 2026-12-07
summary: Control who can read which folders and tables inside a lakehouse.
---

## Before you start

- A lakehouse with a few tables and folders.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Workspace roles are wide. A person with ReadAll can read **everything** in the lakehouse files. What if the Finance table should be seen only by Finance? **OneLake data access roles** solve this. You make a role, choose which tables or folders it can read, and add people to it.

> Note: this feature has moved from preview to wider availability over time. Check Microsoft Learn ("OneLake data access roles") for the present status and limits before using it in production.

## Steps: make a role

1. Open your lakehouse.
2. Click **Manage OneLake data access** (or **Manage OneLake security**, the name changes).
3. Click **New role**. Name it `finance_reader`.
4. Choose the **folders or tables** this role can read. Tick `Tables/finance_*`.
5. On **Assign role**, add the people or groups.
6. Click **Save**.

## Make sure the default role does not undo it

Lakehouses start with a **DefaultReader** role that lets anyone with ReadAll read everything.

1. Open the list of roles.
2. If DefaultReader exists, **edit or remove** it so that people only get what your roles allow.
3. Test with a user who is only in `finance_reader`.

## How it fits with other security

| Layer | Controls |
|---|---|
| Workspace role / item permission | Who can open the item |
| OneLake data access role | Which folders and tables in that item |
| RLS / CLS | Which rows and columns in a table |

Use roles for **who sees which tables**. Use RLS and CLS for **who sees which rows and columns**.

## Good habits

- Name roles by **job**, not person: `finance_reader`, `hr_reader`.
- Add **groups**, never single names.
- Keep a short table: role, what it can read, who owns it.
- Test with a real test user, not only as an admin.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Data access role | A named set of read rights on folders and tables. |
| DefaultReader | The starter role that lets many people read everything. |
| ReadAll | Right to read the raw lakehouse files. |

## Check yourself

Try to answer first. Then open the answer.

??? Why are workspace roles not enough for table-level control?
They are wide. ReadAll can read everything in the lakehouse files.
???

??? What should you check after turning on data access roles?
The DefaultReader role, so it does not give everyone everything.
???

??? Why add groups to roles?
It is easier to manage and review than single names.
???
