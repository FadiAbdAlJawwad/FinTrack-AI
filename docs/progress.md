# Progress — B-07 Walking skeleton: US-03 create wallet

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-07 · Branch: `feat/b-07-create-wallet` · Plan: `docs/work/B-07-plan.md` · Updated: 2026-12-05
Next story: B-20 Kernel hardening (rates) (05 §7; MSE 19 Q6).

## Done
- Block opened: progress reset, lessons L2, 05 §7 B-07 deps and status, OI-11, agent-routing v1.2 (format gate, reviewer calibration).
- B-07 Research section written in docs/work/B-07-plan.md (RQ-1..RQ-10 answered).
- Step 0 completed: retired wallet seeding (C-20, R-04). Deleted WalletMigrationService and its tests, removed references in WalletController and boundaries_test.dart.
- Sub-step A1 contract: declared domain types (`Wallet`, `WalletName`, `WalletKind`, `WalletStatus`, `ValidWalletName`, `InvalidWalletName`, `NewWalletValidation`, `ValidNewWallet`, `InvalidNewWallet`, `WalletStore`) with stub bodies, and written 17 failing tests (16 agent + 1 owner) for AC-03.1, AC-03.2, AC-03.3, AC-03.5, AC-03.6, AC-03.9.
- Sub-step A1 implementation: implemented `WalletName.parse` and `validateNewWallet` in `lib/domain/wallets/`, fixed `InvalidNewWallet.hashCode` with `Object.hashAllUnordered`, making all 17 contract tests pass without changing test expectations.
- Sub-step A2 contract: DriftWalletStore, SystemClock, database/session providers (stubs); 10 failing tests (store 4, providers 5, clock 1).
- Sub-step A2 implementation: DriftWalletStore, SystemClock, session databaseProvider with pending-close registry (P-11), walletIdProvider; 10 contract tests pass (599 total).
- Sub-step B1 contract: CreateWalletUseCase (WalletCreated / WalletRejected) and MessageId stubs; 7 failing tests (use case 5, MessageId 2).
- Sub-step B1 implementation: CreateWalletUseCase (validation inside UnitOfWork, id generated only for valid input) and messageText; 606 pass.
- docs: plan P-21..P-24 + legacy test table + cleanup; Q13 doc fixes (agent-routing R-04 sentence, 05 R-04); lesson 2026-12-02.
- B2a: retired 21 tests of the removed wallet edit path and icon picker (R-04, MSE doc 24).
- Sub-step B2b contract: added lib stubs (`walletFieldErrorText`, `createWalletUseCaseProvider`), new ARB keys (`walletFieldRequired`, `walletNameTooLong`, `amountNegative`, `amountTooManyDecimals`, `amountAboveMaximum`) with updated `openingBalanceLabel`, rewrote `add_wallet_sheet_test.dart` and `wallet_controller_test.dart` to create-only flow, added `wallet_field_error_text_test.dart`, `create_wallet_flow_test.dart`, and characterization test `dashboard_opening_balance_test.dart` (23 tests: 3 PASS, 20 FAIL). Amended by the owner in `e780303` (legacy `FakeWalletRepo`/`currentUserProvider` overrides dropped; MSG-16 asserts the store call; P-14 double tap; format).
- Sub-step B2c implementation: implemented `walletFieldErrorText` with exhaustive switch over `WalletFieldError`, wired `createWalletUseCaseProvider` to dependencies (`unitOfWorkProvider`, `walletStoreProvider`, `domainClockProvider`, `walletIdProvider`), and updated `WalletController.build()` adapter to map Drift `Wallet` stream to `WalletModel` list per P-3/P-25/P-31. The 7 `wallet_field_error_text_test.dart` contract tests and 3 `wallet_controller_test.dart` tests pass. Review-checked (owner gate on a clean tree).
- Sub-step B2d implementation: updated `AddWalletSheet` to create-only flow wired to `createWalletUseCaseProvider` with field-error handling and MSG-16 exception mapping (P-4, P-5, P-7, P-13, P-14, P-26, P-27, P-28); added `walletKindLabel` in `wallet_type_label.dart` (P-32); removed edit `onTap` in `wallets_overview_view.dart` (P-8); removed legacy mutation methods from `WalletController` (P-31). All 596 tests pass. Review-checked (owner gate on a clean tree).
- O1 (baseline fix): `22d28c8` contract amendment drops 6 stale `cross_feature_baseline.txt` entries; `00b6e2f` removes the 6 unused cross-feature imports and their `ignore` lines (controller, sheet). Gate on a clean tree: format 0, analyze clean, 596 pass.
- B3a: contract `2ec5ffe` (stub getters `WalletBalance.walletCurrency`, `walletCurrencyBalanceMinor`; 6 failing tests #21–#26); impl `065388a` (wallet-currency balance without conversion, D13/D14 → null). 602 pass. Review note: `balanceMinor` code refactored (equivalent) although the prompt said untouched.
- B3b: contract `6041f5c` (view test #27) + amendment `30c310d` (negative `findsNothing` scoped to `WalletBalanceTile` with `find.descendant`; the screen-wide finder matched `WalletsTotalCard` USD); impl `dc6cdaf` (per-wallet tile call site in `wallets_overview_view.dart` uses wallet currency, else converted fallback). Owner gate 2026-12-05: format 0, analyze clean, 603 pass.
- Coverage: #27 is a view test (injects `walletsOverviewProvider`), not an end-to-end create flow; AC-03.1 is covered per layer (store, sheet, view), not end-to-end.

## Decisions made in this story
- Scope: US-03 without AC-03.7 (B-14).
- Carried from B-02 (Q2a, 2026-11-26): domain ports `WalletStore`, `TransactionStore` land in B-07; B-02 writers (`WalletsWriter`, `TransactionsWriter`) stay data-internal in `lib/data/drift`.
- Retired wallet seeding (C-20, R-04): new user accounts start with zero wallets.
- Split Sub-step A into A1 (domain types + validation) and A2 (drift store + DB lifecycle). 
- F-A1-1 fixed: InvalidNewWallet.hashCode order-independent; F-A1-2 kept: Wallet uses field equality, not a Set/Map key.
- databaseProvider is FutureProvider<AppDatabase?> (null = signed out); plan P-10 text to be aligned (O3).
- databaseProvider waits for the first auth emission instead of returning null while loading; an auth stream error becomes AsyncError (deviation from P-18 text, align in O3).
- P-21..P-24 (B split, legacy test inventory, AC-03.4 moved to B2, result names); Q13 answered by MSE doc 24 (G-10). 
- P-12 dropped; AC-03.4 = characterization test on Home income (P-23); P-25 adapter maps opening 0 → null (F-P23-2).
- B2d: AddWalletSheet is create-only without pre-selection or client-side validation logic; Save is enabled whenever no save is pending and delegates validation to CreateWalletUseCase.
- P-27..P-32 (owner D6–D11, 2026-12-03): Save enabled unless pending; field-error text + 5 ARB keys; B3 balance in wallet currency; `createWalletUseCaseProvider`; controller `build()` only; `walletKindLabel`.
- Prompt parts (MSE doc 25, in `docs/dev/agent-routing.md`): B2 implementation split into B2c / B2d; B3 split into B3a / B3b.
- D12–D14 (owner 2026-12-03): B3a stubs are throwing getters; a wallet transaction in another currency → `walletCurrencyBalanceMinor` null; no wallet currency → null.
- B3b (reviewer, owner-run 2026-12-05): only the per-wallet tile call site switches to (`walletCurrencyBalanceMinor`, `walletCurrency!`) else (`balanceMinor`, `overview.currency`); tile, unassigned tile and total unchanged.
- F1 (B3b tile `'—'` "mojibake") was a false finding: the file is correct UTF-8; PowerShell 5.1 `Get-Content` displayed it wrongly; the agent change was reverted.

## Next
- Story close (O4): `git push -u origin feat/b-07-create-wallet`, PR, test-count note (606 → 585 → 596 → 602 → 603), squash title per G-5; drop `stash@{0}` (rejected pro run) if not needed.
- Optional: unsorted import in `create_wallet_flow_test.dart` (after `hooks_riverpod`); fix only when the file is next touched.

## Open questions   
- MSE Q23: agent-routing template "CI fails if any file under test/ changes after that commit" vs G-10 contract amendments (Q13 answered by MSE doc 24).
- MSE Q14: skip record re-fetch path (US-14).
- B-08 research: M-10 seeding writes Firestore directly or local + outbox (MSE 21 Q10).
- Moved out of B-07: S1 to B-14/B-18; S2, S5 to B-10/B-11.
- Carried from B-02 Q2c (MSE, may block B-07 read path): domain-level failure type for `CorruptStoredValueException` if features must handle it (ADR-0001 `features → domain ← data`).
- Carried from B-02 (MSE, before US-14): F1 no `held` → `pending` transition in ADR-0010; F2 Firestore codes outside rule 7 have no class; F3 `preferences` create is `set`, a write before first restore overwrites the other device's document.
- MSE Q15: "Operations per collection" and "Outbox `keys` per collection" tables live only in `docs/work/B-02-plan.md` (owner approved 2026-11-22/23); ADR-0010 is accepted (D-7), so record them in an amending ADR, then delete the plan file.
- MSE Q22: routing change: contract in Claude Code with permissions.deny, implementation with deny on test/** (evidence: B2d baseline write, lessons 2026-12-03).
- MSE Q24: doc 25 part IDs "P-<n>a" (example P-8b) collide with decision IDs P-xx (P-29 vs P-29a); doc 25 F4 also cites 24 C4 "B2" as a part ID, so amendment 22d28c8 "contract(B-07): B2 amendment" reads as a part commit. B-07 keeps B2a..B3b.
- MSE F2: `formatMoney` (`lib/features/currency/presentation/utils/money_format.dart`, not the `lib/core` formatter AGENTS.md names) uses `NumberFormat.currency` without `locale` → follows `Intl.defaultLocale`; may break BR-30 (Latin digits) in the ar UI [I, unverified]. Outside B-07.
