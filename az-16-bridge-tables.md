---
title: Bridge tables in the star schema
tag: Project
date: 2026-12-07
summary: What a bridge table is, when it is needed and how it applies to the settlement Gold layer.
---

## Prerequisites

- Lesson 15 done: the Gold star schema exists
- You understand fact, dimension and grain

## What a bridge table is

A star schema works when every fact row points to exactly one row in each dimension: one payment has one partner, one settlement has one provider. Some business relationships are many-to-many. A bridge table sits between the two sides and stores one row for every pair that belongs together, turning one many-to-many relationship into two one-to-many relationships.

```text
Without a bridge (not allowed in a star schema):
fact_A * ─────── * fact_B / dimension
With a bridge:
fact_A 1 ──── * bridge_table * ──── 1 fact_B / dimension
```

| Term | Meaning |
|---|---|
| Many-to-many | One row on the left can match many rows on the right, and one row on the right can match many rows on the left |
| Bridge table | A table of key pairs (plus optional allocation or weight columns) that links the two sides |
| Allocation or weight column | The share of an amount that belongs to each pair, used to avoid counting the same money twice |

Does the current Gold model have a bridge table?

No. Every relationship in the current model is many-to-one:

| Fact | Dimension | Relationship |
|---|---|---|
| fact_bank_payment | dim_partner, dim_date | Each payment has one partner and one settlement date |
| fact_tpa_settlement | dim_partner, dim_provider, dim_date | Each settlement has one provider and one service date |
| fact_repair_invoice | dim_partner, dim_repair_shop, dim_date | Each invoice has one shop and one invoice date |
| fact_data_quality_issue | dim_partner, dim_date | Each issue belongs to one partner and one file date |

A bridge table is added only when the business data contains a real many-to-many relationship. The partner files in this project do not contain one, so the model does not need one.

A related pattern already in the model: multi-valued attributes

In Silver, one record can have several data quality problems, stored as a list in dq_errors (for example [MISSING_CLAIM_ID, NEGATIVE_AMOUNT]). A list column cannot be filtered or counted easily in a report. Gold solves this the same way a bridge does: explode creates one row per record and issue code in fact_data_quality_issue.

```text
Silver: BNK202610120007 dq_errors = [NEGATIVE_AMOUNT]
TPA202610120005 dq_errors = [MISSING_APPROVED_AMOUNT]
Gold: record_ref issue_code
BNK202610120007 NEGATIVE_AMOUNT
TPA202610120005 MISSING_APPROVED_AMOUNT
```

If a record had two issues, it would produce two rows. This is the bridge idea applied to a list: one row per pair (record, issue).

Common confusion: shared claim_id is not a bridge case

All three payment facts contain claim_id. Joining the facts directly to each other on claim_id creates many-to-many relationships between facts, which gives wrong totals. The correct design is a shared (conformed) dimension:

```text
fact_bank_payment * ──┐
fact_tpa_settlement * ──┼── 1 dim_claim (claim_id, claim_type, claim_status, claim_amount)
fact_repair_invoice * ──┘
```

dim_claim would be built from fin.claims_ref (the claims copied from PostgreSQL). Each fact row still points to one claim, so these are ordinary many-to-one relationships. Reports can then show, for one claim, the bank payments, TPA settlements, and repair invoices side by side.

When this project would need a bridge table

Scenario 1: one payment covers several repair invoices

A bank sends one payment to a repair shop that settles several invoices at once, and one large invoice may be paid in two payments. Payments and invoices are then many-to-many.

| bank_ref | invoice_no | allocated_amount |
|---|---|---|
| BNK202611010001 | INV-20261028-001 | 1650.00 |
| BNK202611010001 | INV-20261028-002 | 1500.00 |
| BNK202611010002 | INV-20261028-003 | 1200.00 |
| BNK202611050004 | INV-20261028-003 | 1200.00 |

BNK202611010001 pays two invoices; INV-20261028-003 is paid by two payments. The bridge table bridge_payment_invoice holds one row per payment and invoice pair, with the amount allocated to that pair.

```text
fact_bank_payment 1 ──── * bridge_payment_invoice * ──── 1 fact_repair_invoice
(bank_ref) (bank_ref, invoice_no, (invoice_no)
allocated_amount)
```

The source of this data is a remittance or allocation file from the bank, listing which invoices each payment covers. It would be loaded through Bronze and Silver like the other partner files. Example Gold build:

```sql
CREATE OR REPLACE TABLE insurance.gold.bridge_payment_invoice
LOCATION 'abfss://lakehouse@insuranceadls26.dfs.core.windows.net/gold/bridge_payment_invoice'
AS
SELECT a.bank_ref,
a.invoice_no,
a.allocated_amount,
current_timestamp() AS _gold_loaded_at
FROM insurance.silver.payment_allocation a
JOIN insurance.gold.fact_bank_payment p ON p.bank_ref = a.bank_ref
JOIN insurance.gold.fact_repair_invoice i ON i.invoice_no = a.invoice_no
WHERE a.dq_status = 'VALID';
```

Totals use allocated_amount from the bridge, not the payment amount, so a payment split across two invoices is not counted twice.

Scenario 2: one claim has several parties

An insurance claim can involve several people (policyholder, driver, injured passenger), and one person can appear on several claims. A bridge table bridge_claim_party with one row per claim and party, plus the party role, links dim_claim and dim_party.

| claim_id | party_key | party_role |
|---|---|---|
| 164 | 501 | Policyholder |
| 164 | 502 | Injured passenger |
| 190 | 501 | Policyholder |

Bridge tables in Power BI

1. Load the bridge table with the facts and dimensions.
2. Create a relationship from the first table to the bridge: one-to-many (for example fact_bank_payment[bank_ref] 1 to bridge_payment_invoice[bank_ref] many).
3. Create a relationship from the second table to the bridge: one-to-many (fact_repair_invoice[invoice_no] 1 to bridge_payment_invoice[invoice_no] many).
4. Set the cross-filter direction to **Both** on one of the two relationships only, so filters pass through the bridge in the direction the report needs.
5. Build measures on the allocation column, for example Allocated Amount = SUM(bridge_payment_invoice[allocated_amount]).
6. Hide the bridge table in report view; it is used for filtering, not displayed.

Bidirectional filters can produce ambiguous paths in larger models. Keep them on the bridge relationship only and test totals against Silver.

Summary

| Situation | Design |
|---|---|
| Each fact row has one value of the dimension | Normal many-to-one relationship (current model) |
| A record has a list of values (dq_errors) | Explode to one row per pair (fact_data_quality_issue) |
| Several facts share the same business key (claim_id) | Shared dimension (dim_claim), not a bridge |
| Real many-to-many between business entities (payment and invoices, claims and parties) | Bridge table with an allocation or role column |

## Check yourself

Try to answer each question before you open it.

??? What is a bridge table and when do you need one?
A table that resolves a many-to-many relationship between a fact and a dimension. A star schema needs it only when a fact row legitimately relates to several dimension rows.
???

??? What goes wrong in a report without it?
Joining many-to-many directly multiplies rows, so totals are overstated.
???
