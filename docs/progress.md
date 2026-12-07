# Progress — B-03 Spike N-5: Frankfurter v2 historical range request

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-03 · Branch: to be decided in the plan (G-1: a spike adds no behavior) · Plan: `docs/work/B-03-plan.md` (not written yet) · Updated: 2026-12-07

## Done
- Block opened: progress reset, 05 §7 B-06 done (merged `5730ee2`) and B-03 doing, `docs/work/B-06-plan.md` deleted (repo-map: plan deleted when the item merges), lesson 2026-11-19 extended (G-5 broken a third time at B-06).

## Decisions made in this story
- B-03 picked as the next story (owner 2026-12-07).

## Next
- Plan: spike question, probe method, output (finding in ADR-0005 terms for B-12), branch or docs-only per G-1.

## Open questions
- MSE (B-06 R9): moving a transaction into a wallet whose `hasTransactions` is false is allowed (ADR-0008 checks exists, not deleted, not archived only), so that wallet stays deletable (I-14) while it holds a transaction. Require the flag on move (writer flags it in the same batch) or accept?
- B-06 rules without a dedicated test: transfer from a missing wallet (`getAfter` of a missing document always denies, so no test can isolate it); deletion protection on budget and preferences updates (same check as the tested wallets, transactions and categories).
- MSE KR (B-20 kernel re-review, OI-6): KR-1 (Medium) `Money` bound is an `assert` only: release builds accept |minor| > 10^12, `plus`/`minus` can exceed it; KR-2 (Low) `parseMoney` builds `RegExp(r'^0+')` per call, no length cap before `trim`; KR-3 (Low) `LocalDate.toIso8601String` negative-year branch is dead; KR-4 (Info) `convert` does not tie `fromRate`/`toRate` to their currencies (B-12).
- MSE: CI check that rejects a PR title not matching `^(feat|fix|docs|refactor|chore|test)\(B-\d+\): .+` (G-5 failed at B-01, B-07 and B-06; lesson 2026-11-19).
- MSE: gate skipped before commits twice (lessons 2026-11-28, 2026-12-05 (d)) → `AGENTS.md` line or pre-commit check.
- MSE F2: `formatMoney` (`lib/features/currency/presentation/utils/money_format.dart`, not the `lib/core` formatter AGENTS.md names) uses `NumberFormat.currency` without `locale`; may break BR-30 in the ar UI [I, unverified].
- MSE Q22: routing change: contract in Claude Code with permissions.deny, implementation with deny on test/** (lessons 2026-12-03).
- MSE Q23: agent-routing template "CI fails if any file under test/ changes after that commit" vs G-10 contract amendments.
- MSE Q24: doc 25 part IDs "P-<n>a" collide with decision IDs P-xx. B-20 uses H1–H6.
- MSE Q14: skip record re-fetch path (US-14).
- MSE Q15: "Operations per collection" and "Outbox `keys` per collection" tables live only in `docs/work/B-02-plan.md`; record them in an amending ADR, then delete the plan file.
- MSE Q2c (from B-02): domain-level failure type for `CorruptStoredValueException` if features must handle it.
- MSE (from B-02, before US-14): F1 no `held` → `pending` transition in ADR-0010; F2 Firestore codes outside rule 7 have no class; F3 `preferences` create is `set`, a write before first restore overwrites the other device's document.
- B-08 research: M-10 seeding writes Firestore directly or local + outbox (MSE 21 Q10).
- Moved out of B-07: S1 to B-14/B-18; S2, S5 to B-10/B-11. Optional: unsorted import in `create_wallet_flow_test.dart`; fix when the file is next touched.
- Debt (ADR-0007): legacy `rateBetween` returns `double` (`period_totals_provider.dart`, `add_transaction_bottom_sheet.dart`); replaced in B-12/B-13.
