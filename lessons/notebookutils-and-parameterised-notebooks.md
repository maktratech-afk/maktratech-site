---
title: NotebookUtils and parameterised notebooks
tag: Fabric
date: 2026-12-07
summary: Run notebooks from a pipeline or from another notebook, and pass values in and out.
---

## Before you start

- A notebook that works (see "PySpark essentials in Fabric notebooks").

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

A real project has many notebooks. One notebook should be able to receive a value (like the date to load) and return a result. **NotebookUtils** is a helper library already built into Fabric notebooks. (Older code may call it `mssparkutils`. Both names work, but use `notebookutils` for new code.)

## Steps: make a notebook that accepts a parameter

1. In a notebook, make the **first code cell**:

```python
run_date = "2026-01-01"
table_name = "orders"
```

2. Click the **...** at the top right of that cell and choose **Toggle parameter cell**. A small "Parameters" tag appears.
3. In the cells below, use `run_date` and `table_name` in your code.

Now a pipeline can **replace** these values when it runs the notebook.

## Steps: pass values from a pipeline

1. In a pipeline add a **Notebook** activity and pick your notebook.
2. Open **Settings**, then **Base parameters**.
3. Click **+ New**. Name: `run_date`, type: String, value: dynamic content such as `@pipeline().parameters.run_date`.
4. Run the pipeline. The notebook runs with that date.

## Steps: send a result back

At the end of the notebook:

```python
notebookutils.notebook.exit("rows_loaded=1250")
```

In the pipeline the value is available as `@activity('Notebook1').output.result.exitValue`.

## Steps: run one notebook from another

```python
result = notebookutils.notebook.run("nb_silver_clean", 600, {"run_date": "2026-01-01"})
print(result)
```

`600` is the timeout in seconds. The third part is a dictionary of parameters.

## Other useful helpers

```python
notebookutils.fs.ls("Files/")              # list files
notebookutils.fs.mkdirs("Files/archive")   # make a folder
notebookutils.credentials.getSecret("https://myvault.vault.azure.net/", "my-secret")  # read a secret from Key Vault
```

> Warning: never write passwords inside a notebook. Put them in **Azure Key Vault** and read them with `getSecret`.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Parameter cell | A cell whose values can be replaced from outside. |
| exit value | A text that a notebook sends back when it ends. |
| Key Vault | A safe place to keep passwords and keys. |

## Where you use this in the projects

- [Bronze 1: the incremental load](https://maktratech.com/#/post/proj-05-bronze-core-banking) shows the bank pipelines and their control table.

## Check yourself

Try to answer first. Then open the answer.

??? How do you make a cell take parameters?
Use Toggle parameter cell on that cell.
???

??? How does a notebook return a value?
notebookutils.notebook.exit("value").
???

??? Where should passwords be kept?
In Azure Key Vault, read with notebookutils.credentials.getSecret.
???
