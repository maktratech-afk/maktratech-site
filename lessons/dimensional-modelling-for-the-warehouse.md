---
title: Dimensional modelling for the warehouse
tag: Fabric
date: 2026-12-07
summary: Build dimensions and facts with surrogate keys, unknown members and history.
---

## Before you start

- You read "Star schema for Power BI".

## The idea in plain words

Dimensional modelling means: turn clean Silver data into **facts** and **dimensions** so reports are fast and simple. Do the steps in this order and you will avoid most mistakes.

## The four steps

1. **Pick the business process.** For example: card payments.
2. **Decide the grain.** One row per payment.
3. **Pick the dimensions.** Who, what, where, when: customer, merchant, branch, date.
4. **Pick the facts.** The numbers: amount, fee.

## Steps: build a dimension with a surrogate key

A **surrogate key** is a number made by you, like 1, 2, 3. It is stable even if the source system changes its ID.

```sql
CREATE TABLE dbo.dim_customer (
    customer_key   BIGINT,
    customer_id    VARCHAR(20),   -- the ID from the source
    name           VARCHAR(100),
    city           VARCHAR(50),
    valid_from     DATE,
    valid_to       DATE,
    is_current     BIT
);
```

Fabric warehouse does not enforce a primary key, so make keys with `ROW_NUMBER()` in your load query and check them for duplicates.

```sql
INSERT INTO dbo.dim_customer
SELECT ROW_NUMBER() OVER (ORDER BY customer_id) AS customer_key,
       customer_id, name, city, '1900-01-01', '9999-12-31', 1
FROM silver.customers;
```

## Add an Unknown member

Add one row with key `-1`, name `Unknown`. When a fact row has a customer that you cannot find, point it to `-1`. Your totals never lose rows, and joins never drop data.

```sql
INSERT INTO dbo.dim_customer VALUES (-1, 'N/A', 'Unknown', 'Unknown', '1900-01-01', '9999-12-31', 1);
```

## Slowly changing dimensions (SCD)

What happens when a customer moves to a new city?

| Type | What you do | Result |
|---|---|---|
| **Type 1** | Overwrite the old city | No history |
| **Type 2** | Close the old row (`valid_to`, `is_current = 0`) and add a new row | Full history |

Use **Type 2** when reports must show what was true at the time of the sale.

## Build the fact

```sql
CREATE TABLE dbo.fact_payments AS
SELECT d.date_key, c.customer_key, p.amount
FROM silver.payments p
JOIN dbo.dim_date d ON d.full_date = p.payment_date
LEFT JOIN dbo.dim_customer c ON c.customer_id = p.customer_id AND c.is_current = 1;
```

Then replace `NULL` customer keys with `-1`.

## Check your work

- No duplicate surrogate keys in dimensions.
- No fact row with a missing key.
- Fact row count equals the Silver row count (unless you changed the grain on purpose).

## Words you will hear

| Word | Simple meaning |
|---|---|
| Surrogate key | A number you make as the key of a dimension. |
| SCD Type 2 | Keep history by adding a new row for each change. |
| Unknown member | A row for facts with no matching dimension. |
| Grain | What one fact row means. |

## Where you use this in the projects

- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) does all of this for the bank.
- [Bridge tables](https://maktratech.com/#/post/az-16-bridge-tables) handles many-to-many links.

## Check yourself

Try to answer first. Then open the answer.

??? What is a surrogate key?
A stable number you create as the key of a dimension row.
???

??? Why add an Unknown member?
So facts without a matching dimension still count and joins do not drop rows.
???

??? When do you use SCD Type 2?
When reports must show the value that was true at the time of the event.
???
