---
title: M language essentials
tag: Power BI
date: 2026-12-07
summary: Read and change the M code behind Power Query. Five ideas are enough to start.
---

## Before you start

- You used Power Query with clicks (see "Shaping data with Power Query").

## The idea in plain words

Every click in Power Query writes a line of **M**. You can open the code and change it. This helps when clicks cannot do what you need.

## Steps: see the M code

1. In Power Query, click the **Home** tab, then **Advanced Editor**.
2. You see code like this:

```text
let
    Source = Csv.Document(File.Contents("C:\data\sales.csv"), [Delimiter=","]),
    Promoted = Table.PromoteHeaders(Source),
    Typed = Table.TransformColumnTypes(Promoted, {{"amount", type number}}),
    Filtered = Table.SelectRows(Typed, each [amount] > 0)
in
    Filtered
```

## Five ideas

**1. `let ... in`**
Each line inside `let` is a **step**. The line after `in` says which step is the final result.

**2. Steps use the step before**
`Promoted` uses `Source`. `Typed` uses `Promoted`. This is the Applied Steps list you see on the right.

**3. `each` and `_`**
`each [amount] > 0` means "for each row, check the amount column". It is a small function.

**4. Case matters**
`Table.SelectRows` is correct. `table.selectrows` is an error. Names with spaces need `#"Step Name"`.

**5. Types**
Always set column types: `type text`, `type number`, `type date`.

## Steps: add a custom column in M

1. Click **Add Column**, then **Custom Column**.
2. Name: `amount_with_tax`. Formula: `[amount] * 1.09`
3. Click **OK**. Look at the new line in the Advanced Editor.

## Handy functions

| Job | M function |
|---|---|
| Keep rows | `Table.SelectRows(t, each [x] > 5)` |
| Remove columns | `Table.RemoveColumns(t, {"a","b"})` |
| Rename | `Table.RenameColumns(t, {{"old","new"}})` |
| Upper case text | `Text.Upper([name])` |
| Replace text | `Text.Replace([name], "a", "b")` |
| If | `if [x] > 0 then "plus" else "zero"` |

## Parameters make code reusable

In Power Query choose **Manage parameters, New parameter**. Use it in a step like `Folder = FolderPath`. Change the value to move from test to prod.

## Habits

- Keep steps **short and named**.
- Keep **query folding** in mind (see the next lesson).
- Do not paste secrets into M.

## Words you will hear

| Word | Simple meaning |
|---|---|
| M | The language behind Power Query. |
| Step | One named line in a let block. |
| each | Short way to write a function that runs per row. |

## Check yourself

Try to answer first. Then open the answer.

??? What does let ... in mean?
Steps are defined in let, and the step after in is the result.
???

??? How do you open the M code?
Home tab, Advanced Editor.
???

??? Is M case sensitive?
Yes.
???
