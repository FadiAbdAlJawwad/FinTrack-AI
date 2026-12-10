# Progress — B-08 Categories (US-13) + sign-up seeding (M-10)

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-08 · Branch: `feat/b-08-categories` (renamed from the local B-03 branch; carries `178f876`) · Plan: `docs/work/B-08-plan.md` · Updated: 2026-12-09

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
- Manual check (ar, en): new account lands on Wallets with the add sheet open; existing account lands on Home; Settings › Categories opens the screen and back returns to Settings; add sheet field error; delete dialog.
- Close: ADR-0012 Accepted 2026-12-09 with its records (02 v1.8 BR-24 and AC-14.8, 04 rates path, Amended-by lines in ADR-0005, 0006, 0011, 05 §7 B-03); MSE 30 applied (05 §9 OI-21..OI-32, `agent-routing.md` v1.4); plan as built; lessons.

## Decisions made in this story
- Owner 2026-12-07: P-1 branch name; P-2 docs commit content; P-3 fixed ids for default categories, seed = insert-or-ignore + outbox; P-4 `CategoryName` trim, 1..50 code points; P-5 AC-13.2 domain + store part here, record-income UI in B-09.
- MSE 29: Q1 default names from ARB by id, stored `name` = key, I-12 compares with ar and en text; Q2 defaults Food, Transport, Shopping, Entertainment, Fees, Other (expense), Salary, Other (income); Q3 `ensure` categories at session start, outbox only for inserted rows; Q5 + ADR-0013 deleted or missing category read as Other, delete writes no transaction; Q6 AC-13.6 test in B-18, single-device test here; Q8 AC-01.6 router change here.
- MSE 29 Q4, W3–W5: no `baseCurrency` write; no `preferences/main` at creation; AC-01.6 ILS = domain default `displayCurrencyOf(null)` only, UI in B-13 (OI-19); user doc create-if-absent (`runTransaction`) at sign-up and session start, typed failure, never blocks (OI-18).
- Owner 2026-12-07: P-6..P-12 (plan); 2026-12-08: P-7 form = typed Drift expression; D3–D14 (plan); MSE 30 triage (A12 hooks = own `chore(B-08)` commit; A14, A15 routing text; A1–A11, A17 → 05 §9; A13 deferred; A16 waits for the MSE table text). 2026-12-09: ADR-0012 Accepted.

## Next
- Gate on a clean tree → `git push -u origin feat/b-08-categories` (pre-push runs the gate) → PR `feat(B-08): categories and sign-up seeding`; squash title = PR title (G-5).

## Open questions
- MSE Q9: I-12 is checked on one device only: two devices can create the same custom name offline with different ids, so both appear after sync. Accept, or a merge rule in B-18?
- MSE: the commit order slipped 4 times in B-08 (lessons 2026-12-09) and hooks skip tests on commit. Should pre-commit run the story's tests for `feat(` commits?
- MSE A16 (Q15): move the "Operations per collection" and "Outbox `keys` per collection" tables from `docs/work/B-02-plan.md` to the 04 sync section, then delete the plan file; waits for the MSE table text.
