# ADR-0011 — Rate documents: one Firestore document per (date, currency)

Status: Accepted · 2026-12-06 · Decider: Fadi Abd AlJawwad
Amended by: ADR-0012 (Rules bullet, Push bullet, Verification "501 rows → 2 outbox rows")
Amends: ADR-0005 (Storage bullet, Firestore part only) and 04 §6 rates line. Source: MSE 26 D1.
Drivers: write-once rows (I-21, ADR-0003), local/remote key parity (ADR-0010), Spark read quota.

## Context
ADR-0005 stores rates in Firestore as `users/{uid}/rates/{year}` map documents (date → {currency: perUsd}). The approved op table (B-02 plan) writes a new rate with `set`, and the local table key is (date, currency). A `set` without merge on a year document replaces it and deletes every earlier date of that year, so the two records cannot both be implemented. Write-once entries inside a nested map also need a `diff()` rule over map keys, and the outbox key of a year document would hold unrelated dates behind one rejected rate.

## Alternatives
| Option | For | Against |
|---|---|---|
| A. Year map, written with `set(merge)` | 1 read per year of history on restore | New outbox op; write-once rule over a nested map; one outbox key for a whole year; `deleted` on a year document has no meaning; remote granularity differs from the local key |
| B. One document per (date, currency), id `YYYY-MM-DD_CUR` | Same key as the local table; `set` op already approved; write-once = create-only rule; no new op | About 730 reads per year of history on restore (≈1.5% of the Spark daily read quota, once per restore) |
| C. One document per date, map of currencies | Fewer documents | A currency added later for an existing date is an update of a write-once document |

## Decision
B.
- Path: `users/{uid}/rates/{date}_{currency}`, `date` = `YYYY-MM-DD`, `currency` ≠ USD.
- Fields: `date`, `currency`, `perUsdMicros` (int, ADR-0007, ADR-0009 bounds), `serverUpdatedAt`, `deleted` (always false).
- Rules: owner read; `create` only, with schema, bounds, and id = `date + '_' + currency`; `update` and `delete` denied (I-21).
- Push: a range fetch is split into outbox rows of at most 500 writes (Firestore batch limit). A rejected rate write is logged and dropped; it never enters Needs attention, because pull delivers the stored row.
- Everything else in ADR-0005 (USD pivot, fetch policy, lookback, "outdated") is unchanged.

## Consequences
Positive: one key shape locally and remotely; trivial write-once rule; no merge semantics.
Negative: more documents and more reads on restore; a second device that writes the same rate gets a rejected (dropped) write.

## Verification
Emulator rule tests: create valid row allowed; second create, update, and delete denied; id/field mismatch denied; `perUsdMicros` 0 and 10^12 + 1 denied; other uid denied. Unit test: range of 501 rows → 2 outbox rows.
