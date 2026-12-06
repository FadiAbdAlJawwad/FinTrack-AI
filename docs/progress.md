# Progress — B-20 Kernel hardening (rates)

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-20 · Branch: `feat/b-20-kernel-hardening-rates` · Plan: `docs/work/B-20-plan.md` · Updated: 2026-12-06

## Done
- Block opened: progress reset, plan (Research + Plan, owner approved D1–D4), lesson 2026-11-19 extended (G-5 recurrence at B-07), 05 §7 B-07 done and B-20 doing, `docs/work/B-07-plan.md` deleted (repo-map: plan deleted when the item merges).
- H1–H4 contracts complete: 26 I-28 tests added to `test/domain/rates/per_usd_micros_test.dart`.
- H5 implementation complete: `PerUsdMicros.validate` implemented, `PerUsdMicros(int)` factory and `parse` delegate bound checks to `validate`, 32-character text cap added, RegExps hoisted to static final fields, unreachable `whole.isEmpty && fraction.isEmpty` check removed.
- H6 docs: `03-domain` I-28 row + "I-28 Rate text" subsection (MSE doc 21 text), `lib/data/AGENTS.md` folder rule (MSE-3), 05 §9 OI-6 and OI-9 closed.

## Decisions made in this story
- P-1..P-8 in the plan. D1 parts H1–H6; D2 KR-2, KR-3 not fixed here; D3 B-07 plan deleted; D4 branch name (owner 2026-12-05).

## Next
- Close: full owner gate on a clean tree; run `evals/tasks.md` (a folder `AGENTS.md` was added, docs/index.md); push; PR title `feat(B-20): rate validate, text cap and I-28 characterization` (set before "Squash and merge", G-5); test count 603 → 610 → 616 → 623 → 629.

## Open questions
- MSE: KR-1 `Money` bound is assert-only (behavior change if enforced); OI rows for KR-2, KR-3, KR-4 (plan, Kernel re-review).
- MSE: CI check that rejects a PR title not matching `^(feat|fix|docs|refactor|chore|test)\(B-\d+\): .+` (G-5 failed at B-01 and B-07).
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
