# Progress — B-09 Income and expense (US-05)

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-09 · Branch: `feat/b-09-income-expense` · Plan: `docs/work/B-09-plan.md` · Updated: 2026-12-14

## Done
- B-08 closed: merged as `c31dfdc` (squash title "Feat/b 08 categories": 4th G-5 break, lesson 2026-11-19 extended; `main` not rewritten).
- Block opened: progress reset, 05 §7 B-09 doing, C-07 cap 500; 05 §9 OI-33..OI-35 restored (written for B-08 close, missing from `9f9bba1`) and OI-36 added (MSE 31 Q3).
- MSE 31 applied: 02 v1.9 AC-05.11 (note length), AC-05.12 (amount above the maximum).
- OI-30: PR-title check in its own workflow `.github/workflows/pr-title.yml` (`pull_request` opened, edited, synchronize, reopened; title via `env:`; no third-party action). Own file, not a `ci.yml` job: an `edited` event in `ci.yml` would re-run or cancel the test jobs (shared concurrency group). Required check `pr-title` set by the owner after its first run.
- Plan: 13 parts `B09-1`..`B09-13` (about 68 tests).
- B09-1 implemented: Note.parse and the I-01 check replace UnimplementedError('B09-1') stubs; 7 B09-1 contract tests pass.
- B09-2 implemented: parseMoney normalizes Arabic-Indic digits and the Arabic decimal separator, caps raw input at 32 characters; Money has no bound (OI-27 KR-1, KR-2); 6 B09-2 contract tests pass.
- B09-3 implemented: validateIncomeExpense returns all field errors at once (P-6); 8 B09-3 contract tests pass.
- B09-4 implemented: TransactionStore port; checkOverdraft (R-11, AC-05.6); KR-3 LocalDate dead branch removed; 3 B09-4 contract tests pass.
- B09-5 implemented: integer formatter formatMinor/formatBigMinor (BR-30, OI-28, OI-4) and formatLocalDate with ARB month names (BR-32); 7 B09-5 contract tests pass.
- B09-6 implemented (merged with B09-7, owner 2026-12-10): formatMoney is an adapter over the core integer formatter; Intl.defaultLocale no longer changes money text (OI-28); 2 B09-6 tests pass.
- B09-8 implemented: TransactionsWriter.saveIncomeExpense writes one income or expense row and one outbox row; the first transaction of a wallet sets hasTransactions in the same row (OI-12); absent note has no key (AC-05.11); 6 B09-8 tests pass.
- B09-9 implemented: DriftTransactionStore lists income and expense with the effective category (ADR-0013), decodes strictly (OI-26, OI-27), sums R-01 in one SQL aggregate including raw transfer rows, creates through saveIncomeExpense; 8 B09-9 tests pass.
- B09-10 implemented: transactionStoreProvider (DriftTransactionStore with its own TransactionsWriter, per uid, no public writer provider, ADR-0001) and transactionIdProvider (20 characters, Random.secure); 2 B09-10 tests pass.
- B09-11 implemented: RecordTransaction (one UnitOfWork.run: validate, overdraft check for unconfirmed expenses, create) with RecordSaved / RecordRejected / RecordNeedsConfirmation, and transactionsListProvider over TransactionStore.watchAll (decode error as AsyncError, OI-26); shared harness test/support/drift_test_harness.dart (owner approved); 8 B09-11 tests pass.
- B09-12a implemented: 9 ARB keys (en, ar), MessageId.msg06 (MSG-06), transactionFieldErrorText (P-6), prefillFromDraft (P-11 legacy enum → default category ids), activeWalletsProvider + activeCategoriesProvider over the core ports; 6 B09-12a tests pass.
- B09-12b implemented: add sheet on RecordTransaction (MSG-06 confirm, save guard, P-11 prefill on first wallet load, field errors P-6), no type preselected (AC-05.2), child widgets on domain types, categoryDisplayName moved to lib/core/l10n, legacy Edit button and C-21 use case removed; 12 B09-12b tests pass.
- B09-13a implemented: TransactionDetails reads Drift through transactionsListProvider (amount in wallet currency with ISO code, month-name date, note row), Delete hidden until B-11 (P-12), errorMessage logs the runtimeType of unmapped errors (P-13); B09-13 split into 13a/13b/13c (prompt-part limits); 7 B09-13a tests pass.
- B09-13b implemented: the transactions list reads Drift through transactionGroupsProvider (date range and type filter, day groups by LocalDate, decode error shown as MSG-16, not an empty list); legacy filteredTransactionsProvider and transactionTypeFilterProvider deleted; the period totals card stays legacy until B-13 (OI-36); 7 B09-13b tests pass.
- B09-13c implemented: wallet balances come from TransactionStore.balanceOf (R-01, all time; recomputed on every transactions change), conversion to the display currency stays legacy until B-12/B-13 (OI-31); buildWalletsOverview takes per-wallet balances; the 12-month window note is removed (AC-10.1); 26 legacy overview tests retired; 7 B09-13c tests pass.
- Manual check (ar, en) 2026-12-14: M1, M2, M3, M5, M6, M7, M8, M9 OK; Latin digits in both languages (BR-30). M4 Arabic-Indic input not reachable on the device (the numeric keyboard shows Latin digits only); the normalizer is covered by the B09-2 tests. M10 voice not run (owner: provisional pass). M11, M12 legacy as expected (OI-36); Firestore stays empty until push in B-15. Findings: OI-35 still open; Q-A, Q-B answered by MSE 32 (OI-37, OI-38); B-09 debt OI-39, OI-40.
- Close: plan as built (15 parts, 702 → 738 tests); 05 §7 B-09 done; 05 §9 OI-4, OI-7, OI-26, OI-27, OI-28, OI-30 closed, OI-12, OI-14, OI-32 updated, OI-37..OI-40 added; lessons (4 entries).

## Decisions made in this story
- Owner 2026-12-10: P-1 story = B-09; P-2 branch `feat/b-09-income-expense`; P-3 `Transfer` domain type in B-10, balance SQL covers all kinds now (transfer branch tested with raw rows).
- Owner 2026-12-10: plan approved: P-4..P-13 (`docs/work/B-09-plan.md`); R3 amount input rejects `,` grouping (`malformed`).
- MSE 31 (owner accepted 2026-12-10): Q1 note cap 500 code points, trim, empty → absent; Q2 no new MSG-ID, 32-character raw input cap = `malformed` (unit test only); Q3 hide legacy edit and delete until B-11, accept the vanish of legacy Firestore transactions, voice and receipt prefill save through the new path; Q4 one story, push once, OI-28 formatter is the one separable part.
- MSE 32 (owner accepted 2026-12-14): B-09 ships as specified; Q-A default type Expense for manual entry (AC-05.13) and Q-B entry helper for an amount in another currency (AC-05.14, AC-05.15; no conversion at save) are later stories; spec text by MSE (05 OI-37, OI-38).

## Next
- Gate on a clean tree → `git push -u origin feat/b-09-income-expense` (pre-push runs the gate) → PR `feat(B-09): income and expense` (G-5); owner marks `pr-title` required after its first run; after merge `git push hub main`.

## Open questions
- MSE Q9: I-12 is checked on one device only: two devices can create the same custom name offline with different ids, so both appear after sync. Accept, or a merge rule in B-18?
- MSE: the commit order slipped 4 times in B-08 (lessons 2026-12-09) and hooks skip tests on commit. Should pre-commit run the story's tests for `feat(` commits?
- MSE A16 (Q15): move the "Operations per collection" and "Outbox `keys` per collection" tables from `docs/work/B-02-plan.md` to the 04 sync section, then delete the plan file; waits for the MSE table text.
- MSE (OI-33): landing uses "no active local wallet" as the proxy for "new account" (P-10). An existing account without local v2 wallets (legacy data, or a new device before restore) lands on wallet creation, against AC-01.7 wording. Accept the proxy, or decide by Firebase `isNewUser` / account metadata?
