---
title: Row-level and column-level security
tag: Fabric
date: 2026-12-07
summary: Show each person only their own rows and columns, in a warehouse or a model.
---

## Before you start

- A table with a column that says who owns each row, such as a region or an email.

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

**Row-level security (RLS)** hides rows. A Singapore manager sees Singapore rows. An India manager sees India rows. Same report, same table.

**Column-level security (CLS)** hides columns, like salary or phone number, from some people.

You can set both in more than one place. Choose the **lowest** place that all tools go through, so no one finds a side door.

## RLS in the Fabric warehouse (T-SQL)

1. Make a function that decides which rows a person can see:

```sql
CREATE SCHEMA sec;
GO
CREATE FUNCTION sec.fn_region_filter(@region AS VARCHAR(50))
RETURNS TABLE
WITH SCHEMABINDING
AS RETURN
    SELECT 1 AS allowed
    WHERE @region IN (SELECT region FROM dbo.user_region WHERE user_email = USER_NAME());
GO
```

2. Add a security policy on the table:

```sql
CREATE SECURITY POLICY sec.region_policy
ADD FILTER PREDICATE sec.fn_region_filter(region) ON dbo.fact_sales
WITH (STATE = ON);
```

Now each person querying `fact_sales` sees only the regions listed for them in `user_region`.

## CLS in the warehouse

```sql
GRANT SELECT ON dbo.dim_customer (customer_key, name, city) TO [analysts];
```

People in `analysts` can read only those three columns. They cannot read `phone` or `salary`.

## RLS in a semantic model (Power BI)

1. In Power BI Desktop, open the **Modeling** tab and click **Manage roles**.
2. Click **New**, name it `Region`.
3. Pick the table `dim_region` and write the filter:

```text
[email] = USERPRINCIPALNAME()
```

4. Click **Save**.
5. Test: **View as**, tick the role, and type another person's email.
6. After you publish, open the semantic model in the service, choose **Security**, and add people or groups to the role.

![Row-level security](img/b-rls.png)

## Important things

- RLS in the model protects **reports built on that model**. Someone with access to the raw lakehouse files is **not** blocked by it. Control that with item permissions and data access roles.
- People with **Admin, Member or Contributor** rights on the workspace are not limited by model RLS (they can edit the model). Give readers **Viewer** or an app.
- Always **test with View as**.

## Words you will hear

| Word | Simple meaning |
|---|---|
| RLS | Row-level security: hide rows. |
| CLS | Column-level security: hide columns. |
| USERPRINCIPALNAME() | A DAX function that returns the email of the signed-in user. |
| Security policy | A rule in SQL that filters rows. |

## Check yourself

Try to answer first. Then open the answer.

??? What does RLS do?
It shows each person only the rows they are allowed to see.
???

??? Why is model RLS not enough alone?
People with direct access to the lakehouse files or editing rights on the workspace can bypass it.
???

??? How do you test a role in Power BI Desktop?
Use View as and pick the role and a test user.
???
