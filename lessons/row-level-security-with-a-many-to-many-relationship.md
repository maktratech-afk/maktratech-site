---
title: Row-level security with a many-to-many relationship
tag: Interview
date: 2026-12-07
summary: A user can see many regions and a region has many users. How do you secure it?
---

## The question

> Interview: "One manager can be responsible for several regions, and a region can have several managers. How do you do row-level security?"

## What the interviewer wants to hear

That you know simple RLS first, then handle many-to-many using a security table, and you know the traps (bi-directional filters and testing).

> Important: Say the answer out loud in your own words. Use these lines as a guide. Add one real example from a project you built or lab you ran.

## A model answer

"I do not put people into many static roles. I make a **security table** with two columns, user email and region key. It has one row for each allowed pair, so Mei can have three rows and a region can have many rows. I relate it to the region dimension. Then I make **one dynamic role** with a filter on the security table: `[user_email] = USERPRINCIPALNAME()`. The filter has to travel from the security table to the region dimension and then to the fact, so I set the security relationship to **apply the filter in both directions**, just for security. Then I test with **View as** for several users, including someone with two regions, and one with none. I also check that workspace Contributors are not used as readers, because RLS does not limit them."

## Steps

1. Make the table `user_region` with `user_email` and `region_key`.
2. Relate `user_region[region_key]` to `dim_region[region_key]`.
3. On that relationship, tick **Apply security filter in both directions**.
4. In **Manage roles**, create `RegionReader`. On `user_region` use `[user_email] = USERPRINCIPALNAME()`.
5. Publish. Add groups to the role in the service.
6. Test with **View as** for different users.

## Alternative: a DAX rule on the dimension

If you prefer to avoid the both-ways relationship, put a rule on `dim_region`:

```text
dim_region[region_key]
    IN SELECTCOLUMNS (
        FILTER ( user_region, user_region[user_email] = USERPRINCIPALNAME () ),
        "k", user_region[region_key]
    )
```

## Follow-up questions

??? What if a user is in no row of the table?
They see no data. That is the safe default.
???

??? Does RLS protect the lakehouse files?
No. It protects reports on the model. Protect the source with permissions and data access roles.
???

??? Why not one role per region?
It does not scale. A table with one dynamic role is easier to manage and audit.
???

## Mistakes to avoid

- Using bi-directional filters on the whole model instead of only the security link.
- Not testing a user with several regions.

See also: [Row-level security](https://maktratech.com/#/post/row-level-security) and [Relationships and cardinality](https://maktratech.com/#/post/relationships-and-cardinality).
