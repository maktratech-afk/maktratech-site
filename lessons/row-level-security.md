---
title: Row-level security
tag: Power BI
date: 2026-12-07
summary: Show each person only the rows they should see, in the Power BI model.
---

![Row level security](img/h-rls.png)

## Before you start

- A published model and a table that links people to what they may see (like email to region).

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

You have one report for all the regions. The Singapore manager must see only Singapore. **Row-level security (RLS)** does this inside the model, so every report on it is safe. This lesson is the Power BI view. The Fabric lesson "Row-level and column-level security" also covers the warehouse.

![RLS](img/b-rls.png)

## Steps: a static role (simple)

1. In Power BI Desktop click **Modeling**, then **Manage roles**.
2. Click **New**. Name it `Singapore`.
3. Select the table `dim_region` and type the filter: `[country] = "Singapore"`.
4. Click **Save**.

You would need one role per region. This is easy but does not grow well.

## Steps: a dynamic role (better)

1. Make a table `user_region` with columns `user_email` and `region_key`. Link it to `dim_region`.
2. In **Manage roles**, make a role `RegionReader`.
3. On `user_region` add this filter:

```text
[user_email] = USERPRINCIPALNAME()
```

4. Save.

Now one role works for everyone. You just add rows to `user_region`.

## Steps: test

1. In Desktop click **View as**, tick `RegionReader`, tick **Other user** and type an email. Click **OK**.
2. Check that only that person's rows show.

## Steps: assign people after publishing

1. Publish the model.
2. In the service, open the workspace, click **...** next to the **semantic model**, then **Security**.
3. Pick the role, add the people or groups, click **Add**.
4. Use **Test as role** to check again.

## Important facts

- RLS does **not** limit people who are **Admin, Member or Contributor** on the workspace. Give readers **Viewer**, or better an **app**.
- RLS works on the **model**. Anyone with raw access to the source (like the lakehouse files) is not limited. Control that at the source.
- Use **object-level security** (OLS) to hide a whole table or column in the model.
- RLS filters **flow along relationships** from the filtered table to the fact. Keep the model a star.

## Words you will hear

| Word | Simple meaning |
|---|---|
| RLS | Row-level security: hide rows. |
| Role | A set of filter rules in the model. |
| USERPRINCIPALNAME | Gives the email of the signed-in user. |
| OLS | Object-level security: hide tables or columns. |

## Check yourself

Try to answer first. Then open the answer.

??? Why is a dynamic role better than many static roles?
One role works for all, and you manage access by adding rows to a table.
???

??? Does RLS apply to workspace Contributors?
No. Contributors and above can edit the model, so RLS does not limit them.
???

??? How do you test a role?
Use View as in Desktop, or Test as role in the service.
???
