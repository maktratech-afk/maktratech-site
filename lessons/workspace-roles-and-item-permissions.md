---
title: Workspace roles and item permissions
tag: Fabric
date: 2026-12-07
summary: Who can see and change what, from the workspace level down to one item.
---

## Before you start

- A workspace with some items (see "Workspaces, items and licensing").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Fabric has **layers** of access. Think of a building. The workspace is the building, items are rooms, and tables or rows are boxes inside a room. You can give a key to the whole building, or only to one room.

## Layer 1: workspace roles

| Role | Short meaning |
|---|---|
| **Admin** | Full control, including adding and removing people |
| **Member** | Create and edit items, add people with the same or lower role |
| **Contributor** | Create and edit items, run things |
| **Viewer** | See items and read data, but not change them |

Careful: a **Viewer** can read data in the workspace by default, including through SQL endpoints, unless you add finer security. Do not think "Viewer means they can only see reports".

## Layer 2: item permissions (sharing one item)

You can share just **one item** without giving a workspace role.

1. Hover over the item in the workspace and click **...** then **Manage permissions**, or click **Share**.
2. Enter the person or group.
3. Choose the extra rights:
   - **Read** only,
   - **ReadData** (use the SQL endpoint),
   - **ReadAll** (read the underlying OneLake files, for example with Spark),
   - **Build** (for semantic models, let them make their own reports),
   - **Reshare**.
4. Click **Grant**.

Give the **smallest** right that does the job.

## Layer 3: inside the data

Row-level security, column-level security and OneLake data access roles can limit what a person sees inside a table (see the next lessons).

## A simple plan for a project

| Who | What to give |
|---|---|
| Data engineers | **Contributor** or **Member** on dev and test |
| Report builders | **Contributor** on the report workspace |
| Report readers | **No workspace role**. Give them an **app** or **Read/Build** on the semantic model |
| Admins | Two people only, in a security group |

## Rules

- Use **security groups**, not single names.
- Review who has access every few months.
- Prod workspaces: very few people, and no one edits by hand (use deployment).

## Words you will hear

| Word | Simple meaning |
|---|---|
| Role | A set of rights across the whole workspace. |
| Item permission | Rights on one item only. |
| ReadAll | Right to read the raw files of a lakehouse. |
| Principle of least privilege | Give only the access that is needed. |

## Check yourself

Try to answer first. Then open the answer.

??? Can a Viewer read the data of a lakehouse?
Yes, a Viewer can read data in the workspace unless finer security limits it.
???

??? How do you share one item only?
Use Share or Manage permissions on that item.
???

??? Why use security groups?
You manage people in one place and the access follows them.
???
