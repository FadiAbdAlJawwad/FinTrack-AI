# Progress — B-06 Access rules v2 + emulator tests

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-06 · Branch: `feat/b-06-access-rules-v2` · Plan: `docs/work/B-06-plan.md` · Updated: 2026-12-07

## Done
- Block opened: progress reset, plan (Research + Plan, owner approved 2026-12-06), ADR-0011 added (MSE 26 D1; owner accepted 2026-12-06) with ADR-0005 and 04 §6 amended, 03 I-03 and I-05 enforcement + DQ-1 closed, B-02-plan op table fixed (wallet delete marker, rate id), 05 §7 B-20 done and B-06 doing (deploy and R-06 moved to B-15), 05 §9 OI-12..OI-16 added and OI-3, OI-6 updated, `docs/work/B-20-plan.md` deleted, two lessons from B-20.
- `chore(B-06)` `8740fa2`: CI job `rules-test` + C-18 path `'tools/rules-test/*.test.mjs'` + G-10 text (P-6, P-7). ADR-0011 accepted by the owner (2026-12-06).
- `retire(B-06)` `888aaaa`: v1 wallet and transaction rule tests removed (67 → 19; users 17 + default deny 2 kept, P-5).
- Contract R1–R8b (`de33600` … `aab5154`): 79 emulator tests in `tools/rules-test/rules.test.mjs`; under v1 rules 59 pass, 20 fail (red state verified in the cloud emulator on the device files at every part). R8 = rates write denied only. R8b (owner 2026-12-07): tests for date format, wallet status, `systemKey`, `receivedCurrency`, deleted-category update, budget and preferences update, preferences id.
- `feat(B-06): R9` `7a93767`: `firestore.rules` v2, 79/79 (local with the Android Studio JBR, and cloud). Mutation check: 30 rule guards removed one at a time; each removal fails its own deny test (P-9).
- R10: this file and `lessons.md`. 05 §7 status changes at merge.

## Decisions made in this story
- P-1..P-14 in the plan (MSE 26 D1–D4, Q1–Q4; owner D5 deploy at B-15; owner C-18 path 2026-12-06).
- R8b part added before R9 so every rule has an allow and a deny test (`tools/rules-test/AGENTS.md`; owner 2026-12-07).
- R7 assumptions: `effectiveFrom` checked as `is string` only (B-17 writer not written); preferences id `main`, `walletAppearance` optional string (A-5 open); I-15 default-category protection stays Domain only.
- Text caps (P-11) use `matches('(?s)^.{1,N}$')`: code points, inner line breaks allowed (the domain only trims); never `size()` (UTF-16 units).

## Next
- Owner gate on a clean tree (format, analyze, test, `npm test` in `tools/rules-test`), push once (G-4), PR titled `feat(B-06): access rules v2 and emulator tests` (G-5); CI jobs incl. `rules-test` green. Deploy v2 and R-06 are the first step of B-15 (D5).

## Open questions
- MSE (B-06 R9): moving a transaction into a wallet whose `hasTransactions` is false is allowed (ADR-0008 checks exists, not deleted, not archived only), so that wallet stays deletable (I-14) while it holds a transaction. Require the flag on move (writer flags it in the same batch) or accept?
- B-06 rules without a dedicated test: transfer from a missing wallet (`getAfter` of a missing document always denies, so no test can isolate it); deletion protection on budget and preferences updates (same check as the tested wallets, transactions and categories).
- MSE KR (B-20 kernel re-review, OI-6): KR-1 (Medium) `Money` bound is an `assert` only: release builds accept |minor| > 10^12, `plus`/`minus` can exceed it; KR-2 (Low) `parseMoney` builds `RegExp(r'^0+')` per call, no length cap before `trim`; KR-3 (Low) `LocalDate.toIso8601String` negative-year branch is dead; KR-4 (Info) `convert` does not tie `fromRate`/`toRate` to their currencies (B-12).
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
