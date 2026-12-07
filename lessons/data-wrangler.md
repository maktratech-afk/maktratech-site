---
title: Data Wrangler
tag: Fabric
date: 2026-12-07
summary: Clean a table with clicks inside a notebook, and get the Python code for free.
---

## Before you start

- A notebook with a pandas DataFrame, or a Spark DataFrame, with some data in it.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**Data Wrangler** is a screen inside the notebook. You look at your data, click to clean it, and it **writes the code for you**. Good for people who are new to Python, and fast for people who are not.

## Steps: open it

1. In a notebook load some data into a pandas DataFrame:

```python
import pandas as pd
df = pd.DataFrame({
    "name": ["  anil", "MEI ", None, "ravi"],
    "country": ["SG", "SG", "IN", "IN"],
    "amount": ["100", "250", "abc", "50"]
})
```

2. In the ribbon, click **Data**, then **Transform DataFrame in Data Wrangler**. Pick `df`.
3. The Data Wrangler screen opens. On the left are the **operations**. In the middle is your data. At the bottom is the **code preview**.

## Steps: clean the data

1. Click the `name` column. In the operations list, choose **Strip whitespace**, then **Capitalize first character**.
2. Click `name` again and choose **Drop missing values**.
3. Click `amount` and choose **Change column type**. Pick a number type.
4. Look at the right side. It shows the summary of each column: missing values, distinct values, and more.
5. Check the **code preview** at the bottom. Each click is a line of Python.

## Steps: finish

1. Click **Add code to notebook** (top left).
2. A new cell appears with a function `clean_data(df)` and a call. Run it.
3. Keep this cell as part of your notebook. Next time the code runs without the screen.

## When to use it

- Looking at a new data set for the first time.
- Learning the pandas code for common clean-ups.
- Quick fixes on small and medium data.

For very big data, write Spark code or use a Dataflow Gen2.

## Words you will hear

| Word | Simple meaning |
|---|---|
| pandas | A Python library for tables of data. |
| DataFrame | A table in memory. |
| Code preview | The Python that your clicks create. |

## Check yourself

Try to answer first. Then open the answer.

??? What does Data Wrangler give you besides the cleaned data?
The Python code for every step you clicked.
???

??? How do you put the code in your notebook?
Click Add code to notebook.
???

??? When is Data Wrangler not the best tool?
For very big data. Use Spark or a dataflow.
???
