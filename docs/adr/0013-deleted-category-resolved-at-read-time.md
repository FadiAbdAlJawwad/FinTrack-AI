# ADR-0013 — Deleted or missing category resolved at read time

Status: Accepted · 2026-12-07 · Decider: Fadi Abd AlJawwad
Amends: 03 I-22 (references "move" → "read as"), spec AC-13.4 and AC-13.6 wording. Source: MSE 29 Q5, round 2 V1–V4, round 3 W1.
Drivers: I-22, AC-13.4, AC-13.6, ADR-0010/3 (one row = one batch), Firestore batch limit (500 writes), Spark write quota.

## Context
Deleting a custom category must show its transactions under the matching "Other" system category (AC-13.4), including transactions another device records offline in that category (AC-13.6). Rewriting every referencing transaction produces one write per transaction: above 500 the change no longer fits one batch (ADR-0010/3), and AC-13.6 needs a reconciliation pass after every pull that re-writes orphans through the outbox. A transaction can also arrive before its category in a pull, because related documents can arrive on different pages.

## Alternatives
| Option | For | Against |
|---|---|---|
| A. Rewrite references through the outbox on delete, and again after pull (AC-13.6) | Stored data equals displayed data | Unbounded writes per delete; batch split breaks ADR-0010/3; reconciliation code in sync; races repeat it on every device |
| B. Resolve at read time: effective category of an income or expense = matching "Other" when its category row is missing or deleted | Delete = category tombstone + its budget tombstones in one row; AC-13.6 holds by construction; no sync code; missing rows self-heal | Every transaction read path applies the rule; stored `categoryId` may name a deleted category |

## Decision
B.
- Effective category, for `kind IN ('income','expense')` only: `CASE WHEN c.id IS NULL OR c.deleted THEN <otherExpense | otherIncome id by kind> ELSE t.category_id END` over `LEFT JOIN categories c`. Transfers (`category_id` NULL) are never mapped. Fees keep the Fees system category, which is never deleted (I-15).
- The rule lives in one place in `lib/data` (one SQL fragment or view) used by every transaction query, balance, report and budget computation.
- Delete of a custom category writes only its tombstone and the tombstones of its budgets, in one outbox row; no transaction is written.
- Edit of a transaction: the form shows the effective category. On save, `categoryId` = "Other" is sent only when the stored category row exists and is deleted; when the row is missing, the stored id is kept (the category may still arrive by pull).
- Server rules do not check categories on transaction writes (MSE 26 Q4).

## Consequences
Positive: bounded writes per delete; no batch splitting; AC-13.6 needs no reconciliation; a transaction pulled before its category shows "Other" until the category arrives, then its real category, with nothing stored.
Negative: every read path depends on the rule (a query that bypasses it shows a deleted category); stored ids of deleted categories persist in local and remote data; exports must apply the same rule.

## Verification
Unit/DB tests: transaction in a deleted category reads as Other (income → otherIncome, expense → otherExpense); category row missing → Other, then real category after insert; transfer with NULL category is not mapped; delete of a category with N transactions writes one outbox row with no transaction write; edit of an amount when the category is deleted sends `categoryId` = Other; when the category row is missing, the stored id is kept. B-18: AC-13.6 two-device test.
