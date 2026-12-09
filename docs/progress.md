# Progress — B-08 Categories (US-13) + sign-up seeding (M-10)

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-08 · Branch: `feat/b-08-categories` (renamed from the local B-03 branch; carries `178f876`) · Plan: `docs/work/B-08-plan.md` (next commit) · Updated: 2026-12-07

## Done
- B-03 closed: 05 §7 B-03 done, findings and ADR-0012 status in OI-17 (MSE 28 Q6). ADR-0012 enters only as Accepted, after N5-4 (≥ 2026-12-09).
- Block opened: progress reset, 05 §7 B-08 doing, Depends edits (MSE 21 Q10: B-08 → B-07; B-12 → kernel, B-03, B-20; B-15 + B-06), B-18 gains the AC-13.6 test.
- MSE 29 applied: ADR-0013 (Accepted 2026-12-07); 02 v1.7 (AC-13.4, AC-13.6 wording, AC-13.7); 03 I-22 and Category lifecycle; OI-16 closed, OI-13 decided, OI-17..OI-20 added.
- C1a implemented: CategoryName.parse and defaultCategories replace UnimplementedError('C1a') stubs; 7 C1a contract tests pass.
- C1b implemented: validateNewCategory, categoriesOffered, displayCurrencyOf replace UnimplementedError('C1b') stubs; 7 C1b contract tests pass.
- C2a contract: CategoryStore port (ensureDefaults, create, watchActive, activeNames).
- C2b implemented: CategoriesWriter and DriftCategoryStore replace UnimplementedError('C2b') stubs; 8 C2b contract tests pass.
- C3a contract: deleteCustom port and DeleteCategoryResult; C3b contract: 9 tests (#23–#31).
- C3b implemented: tombstoneWithBudgets, effectiveCategoryJoin, effectiveCategoryId, DriftCategoryStore.deleteCustom replace UnimplementedError('C3b') stubs; 9 C3b contract tests pass.
- C4a contract: UserDocumentGateway port and EnsureUserDocumentResult; C4b implemented: FirestoreUserDocumentWriter create-if-absent; 5 C4b contract tests pass.
- C4c implemented: categoryStoreProvider, userDocumentGatewayProvider, ensureDefaultCategoriesProvider, ensureUserDocumentProvider; 5 C4c contract tests pass.
- C4d: legacy sign-up and Google sign-in call UserDocumentGateway (create-if-absent, no baseCurrency, isNewUser-independent); 2 C4d contract tests pass.
- C4e: landingAfterAuth, activeWalletProbeProvider (waits for the current uid, bounded), sessionHooksProvider; 7 C4e contract tests pass.
- C4f: WalletsScreen opens the add sheet once from ?create=1 (D5); 3 C4f contract tests pass.
- C4g: router wiring — auth-screen exit uses landingAfterAuth with the wallet probe; goRouterProvider watches sessionHooksProvider; /walletsScreen?create=1 opens the add sheet.
- C5a: category texts (ar, en), categoryIdProvider, categories route constants (D7–D14 approved 2026-12-08).
- C5b: categoryDisplayName, reservedCategoryNames, categoryFieldErrorText; 4 C5b contract tests pass.
- C5c: orderForDisplay, categoriesProvider, CategoryActions (create and delete in one UnitOfWork.run); 7 C5c contract tests pass.
- C5d: CategoriesScreen (tabs, list, delete with confirmation, MSG-16 + retry), AddCategorySheet, confirmDeleteCategory; 8 C5d contract tests pass.
- C5e: Settings › Categories entry (route name, no cross-feature import); #73 passes.
- C5f: /categoriesScreen top-level route (D14).

## Decisions made in this story
- Owner 2026-12-07: P-1 branch name; P-2 docs commit content; P-3 fixed ids for default categories, seed = insert-or-ignore + outbox; P-4 `CategoryName` trim, 1..50 code points; P-5 AC-13.2 domain + store part here, record-income UI in B-09.
- MSE 29: Q1 default names from ARB by id, stored `name` = key, I-12 compares with ar and en text; Q2 defaults Food, Transport, Shopping, Entertainment, Fees, Other (expense), Salary, Other (income); Q3 `ensure` categories at session start, outbox only for inserted rows; Q5 + ADR-0013 deleted or missing category read as Other, delete writes no transaction; Q6 AC-13.6 test in B-18, single-device test here; Q8 AC-01.6 router change here.
- MSE 29 Q4, W3–W5: no `baseCurrency` write; no `preferences/main` at creation; AC-01.6 ILS = domain default `displayCurrencyOf(null)` only, UI in B-13 (OI-19); user doc create-if-absent (`runTransaction`) at sign-up and session start, typed failure, never blocks (OI-18).

## Next
- Manual check (ar/en screenshots), then close docs commit.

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
- Moved out of B-07: S1 to B-14/B-18; S2, S5 to B-10/B-11. Optional: unsorted import in `create_wallet_flow_test.dart`; fix when the file is next touched.
- Debt (ADR-0007): legacy `rateBetween` returns `double` (`period_totals_provider.dart`, `add_transaction_bottom_sheet.dart`); replaced in B-12/B-13.
