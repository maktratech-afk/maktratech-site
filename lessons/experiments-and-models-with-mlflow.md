---
title: Experiments and models with MLflow
tag: Fabric
date: 2026-12-07
summary: Train a small model, track every try, and save the best one.
---

## Before you start

- A notebook linked to a lakehouse.
- A little Python. You do not need to know machine learning in depth.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

When you train a model you try many settings. After a week you forget which setting gave the best result. **MLflow** is a notebook helper that writes it all down for you: the settings, the score and the model itself. Fabric has MLflow built in.

| Word | Plain meaning |
|---|---|
| **Experiment** | A folder for all tries at one problem |
| **Run** | One try, with its settings and results |
| **Model** | The trained result you can use later |

## Steps: track one run

In a notebook cell:

```python
import mlflow
from sklearn.datasets import load_diabetes
from sklearn.ensemble import RandomForestRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import mean_squared_error

X, y = load_diabetes(return_X_y=True)
X_train, X_test, y_train, y_test = train_test_split(X, y, random_state=1)

mlflow.set_experiment("diabetes-demo")

with mlflow.start_run(run_name="rf-100-trees"):
    n = 100
    model = RandomForestRegressor(n_estimators=n, random_state=1).fit(X_train, y_train)
    rmse = mean_squared_error(y_test, model.predict(X_test)) ** 0.5
    mlflow.log_param("n_estimators", n)
    mlflow.log_metric("rmse", rmse)
    mlflow.sklearn.log_model(model, "model")
print("done")
```

Run it again with `n = 300`. You now have two runs.

## Steps: compare runs

1. In your workspace, open the item named `diabetes-demo` (type **Experiment**).
2. You see a list of runs with their parameters and `rmse`.
3. Tick two runs and click **Compare**.
4. The best run has the **lowest** rmse (for error scores, smaller is better).

## Steps: save the best model

1. Open the best run and click **Save run as ML model** (or use the **Register model** option).
2. Give it a name, like `diabetes_rf`. A new **ML model** item appears with version 1.
3. Later load it in code and use it:

```python
model = mlflow.sklearn.load_model("models:/diabetes_rf/1")
```

## Autolog: the lazy way

```python
mlflow.autolog()
```

Put this before training. MLflow records many settings and scores for you.

## Good habits

- Always set a random seed so results can be repeated.
- Give runs clear names.
- Keep the data version in a `log_param`, so you know which data made the model.

## Words you will hear

| Word | Simple meaning |
|---|---|
| Experiment | A group of runs for one problem. |
| Run | One training try. |
| Metric | A score, like rmse. |
| Register | Save a model with a name and a version. |

## Check yourself

Try to answer first. Then open the answer.

??? What does MLflow track?
Settings (parameters), scores (metrics) and the model for each run.
???

??? For rmse, is a higher or lower number better?
Lower. It is an error score.
???

??? What does mlflow.autolog() do?
It records many settings and scores for you automatically.
???
