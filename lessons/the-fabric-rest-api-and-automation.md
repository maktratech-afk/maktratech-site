---
title: The Fabric REST API and automation
tag: Fabric
date: 2026-12-07
summary: Control Fabric from code: list workspaces, run a pipeline and read the result.
---

## Before you start

- Basic Python or PowerShell.
- An Entra app (service principal), and a tenant setting that allows service principals to use Fabric APIs. Ask your admin.
- The service principal must be added to the workspace as a member.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

Everything you click in Fabric can also be done with a web address and a message. This is the **REST API**. It lets a script do things on a schedule, or a build system (Azure DevOps, GitHub Actions) do things when code changes.

The address always begins with: `https://api.fabric.microsoft.com/v1`

## Step 1: get a token (a temporary pass)

For testing on your own PC, with the Azure CLI installed and logged in:

```bash
az login
az account get-access-token --resource https://api.fabric.microsoft.com --query accessToken -o tsv
```

For automation, use a **service principal** (an identity for a script) with the scope `https://api.fabric.microsoft.com/.default`.

## Step 2: list your workspaces (Python)

```python
import requests
token = "<paste the token here>"
r = requests.get("https://api.fabric.microsoft.com/v1/workspaces",
                 headers={"Authorization": f"Bearer {token}"})
for w in r.json()["value"]:
    print(w["id"], w["displayName"])
```

## Step 3: run a pipeline

You need the workspace ID and the item ID of the pipeline (you can see both in the page address).

```python
ws = "<workspace-id>"
item = "<pipeline-item-id>"
url = f"https://api.fabric.microsoft.com/v1/workspaces/{ws}/items/{item}/jobs/instances?jobType=Pipeline"
r = requests.post(url, headers={"Authorization": f"Bearer {token}"})
print(r.status_code)          # 202 means accepted
print(r.headers.get("Location"))  # a web address to check the job status
```

Open the address in the `Location` header with a GET to see if the job is running, completed or failed. For a notebook, use `jobType=RunNotebook`.

## What teams automate

| Task | Why |
|---|---|
| Create a workspace and add groups | Same set-up every time |
| Run a pipeline after a deployment | Smoke test |
| Refresh a semantic model | After data lands |
| Export and check item lists | Audit |

## Rules

- **Never** put a secret or token inside code you save in Git. Keep them in Key Vault or in pipeline secrets.
- Read the **response code**. Check for `429 Too Many Requests` and wait before trying again.
- Use the official **Fabric CLI** or **semantic-link** library when they do the same job in fewer lines.

## Words you will hear

| Word | Simple meaning |
|---|---|
| REST API | A way to control a service with web requests. |
| Token | A temporary pass that proves who you are. |
| Service principal | An identity for a script or app. |
| 202 | The HTTP code for "accepted, working on it". |

## Check yourself

Try to answer first. Then open the answer.

??? What is the base address of the Fabric REST API?
https://api.fabric.microsoft.com/v1
???

??? What does HTTP 202 mean for a job request?
The request was accepted and the job is running or queued.
???

??? Where should tokens and secrets be kept?
In Key Vault or pipeline secrets, never in Git.
???
