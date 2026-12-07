---
title: Environment strategy: dev, test, prod
tag: Fabric
date: 2026-12-07
summary: How many workspaces, how to name them, and who gets access.
---

## Before you start

- You know workspaces and deployment pipelines.

## The idea in plain words

An **environment strategy** is a simple plan: what workspaces do we have, what does each one do, and how does work move between them. A clear plan prevents "who changed prod?" problems.

## A good starting layout

| Workspace | Purpose | Who can change it |
|---|---|---|
| `proj-dev` | Build and experiment | Data engineers |
| `proj-test` | Check with real-like data. Run tests | A few engineers and testers |
| `proj-prod` | The real thing | Nobody by hand. Deployment only |

For a medallion project you can also split by **layer**: `proj-bronze`, `proj-silver`, `proj-gold`. This helps with security (not everybody needs Bronze) but adds more things to manage. Start simple.

## Naming

Use a pattern, like `<project>-<env>`: `bank-dev`, `bank-test`, `bank-prod`. Items inside: `lh_`, `wh_`, `nb_`, `pl_` prefixes. No environment names inside item names, because items move between stages with the same name.

## What changes between environments?

| Thing | Dev | Test | Prod |
|---|---|---|---|
| Data | Small sample | Copy of real data, masked if private | Real data |
| Capacity | Smallest | Medium | Right-sized, with alerts |
| Schedule | Off or manual | Same as prod, to test it | On |
| Access | Engineers | Engineers and testers | Few admins, many readers by app |

Use **variable libraries**, **deployment rules** or **parameters** for these differences. Never edit the code per environment.

## A simple release flow

1. Work in a feature branch and a personal or dev workspace.
2. Pull request, review, merge to `dev`.
3. Deploy to `test`. Run checks.
4. Deploy to `prod`. Check the first scheduled run.
5. Write a short release note.

## Mistakes to avoid

- One workspace for everything ("we will split it later").
- Real private data in dev without masking.
- Prod schedules that nobody watches.
- Hard-coded server names inside notebooks.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Environment | One copy of the system for one purpose, like dev or prod. |
| Masking | Hiding real private values with fake ones. |
| Release note | A short note about what changed in a release. |

## Where you use this in the projects

- [Bronze 1: the incremental load](https://maktratech.com/#/post/proj-05-bronze-core-banking) shows the bank pipelines and their control table.

## Check yourself

Try to answer first. Then open the answer.

??? Why not edit prod by hand?
Mistakes reach users at once and nobody can trace the change.
???

??? How do you handle different servers in test and prod?
Use variable libraries, deployment rules or parameters. Do not change the code.
???

??? Why mask data in dev?
So engineers do not see private real data they do not need.
???
