---
title: Multi-environment CI/CD for a team of ten
tag: Interview
date: 2026-12-07
summary: Branches, workspaces, deployment and testing for a real team.
---

## The question

> Interview: "Ten people work on one Fabric project. How do you organise CI/CD?"

## What the interviewer wants to hear

A simple, believable flow: Git, dev/test/prod, review, deployment, secrets and rollback.

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I use **three workspaces**: dev, test and prod. The dev workspace is connected to the **`dev` branch** in Git. Each person works on a **feature branch**, often in their own workspace, and opens a **pull request**. A teammate reviews. After merge, the dev workspace is updated. A **deployment pipeline** then moves items to test and to prod. Differences like server names are handled by **variable libraries** or deployment rules, never by editing code. Only the pipeline and a few admins can change prod. For safety I run **checks** after each deploy: a smoke test pipeline and data quality checks. Secrets stay in **Key Vault**. If a release is bad, I **roll back** by deploying the previous version."

## The flow

```text
feature branch  ->  pull request + review  ->  dev branch
dev workspace (Git synced)  ->  deployment pipeline  ->  test  ->  prod
```

## Steps to set it up

1. Make `team-dev`, `team-test`, `team-prod` workspaces. Give roles to **groups**.
2. Connect `team-dev` to the Git repo, branch `dev`, folder `/fabric`.
3. Agree on rules: branch names, small pull requests, one reviewer minimum.
4. Make a **deployment pipeline** with the three stages.
5. Put environment settings into a **variable library** with a value set per stage.
6. Add a **smoke test** that the pipeline runs after each deploy.
7. Write a one-page release checklist and a rollback step.

## Who can do what

| Who | Dev | Test | Prod |
|---|---|---|---|
| Engineers | Edit | Deploy | Read only |
| Lead or release manager | Edit | Deploy | Deploy |
| Readers | None | None | Through an app |

## Follow-up questions

??? What if two people change the same notebook?
Use short-lived branches and small pull requests. Merge conflicts are solved in Git before the change goes to dev.
???

??? Does Git store the data?
No. It stores the definitions (code and settings). Data stays in OneLake.
???

??? How do you handle a hotfix in prod?
Make the fix on a branch from the production code, review quickly, deploy to test then prod, then merge it back to dev so it is not lost.
???

## Mistakes to avoid

- Everyone editing in prod "just this once".
- Hard-coded server names in notebooks.
- No rollback plan.

See also: [Git integration](https://maktratech.com/#/post/git-integration-for-fabric-items), [Deployment pipelines](https://maktratech.com/#/post/deployment-pipelines) and [Variable libraries](https://maktratech.com/#/post/variable-libraries).
