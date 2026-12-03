# Implementation Plan — B-07 Walking skeleton: US-03 create wallet

## Research corrections (apply before the Plan section)

| Where | Replace with |
|---|---|
| RQ-1 item 13 `wallet_display_name.dart` | **Leaves** unchanged. Drift ids never equal `'cash'/'bank'/'paypal'/'other'`, so it returns the stored name. Legacy transactions still import it. |
| RQ-1 items 1, 2 (Firestore datasource, repository) | **Leaves** in place, unreferenced by `walletControllerProvider` after B-07. Removal + their 3 test files: carried to B-06 (P-2). |
| RQ-4 last bullet | Decided (MSE 22 Q18): one file per uid, `fintrack_<uid>.sqlite` in the app support directory; session-scoped provider; sign-out closes, does not delete, until B-15. |
| RQ-10 last-but-one bullet | MSG-16 = existing ARB key `unknownError` (MSE 23 Q19). The ID is asserted through one `MessageId → ARB key` map (P-7). |
| Open questions 1–3 | 1 (Q2c): not blocking for B-07, see P-13. 2: MSE 22 Q18. 3: MSE 22 Q17 (accept loss; dev builds only until B-09). |

## Plan

### Decisions (owner approves each)

| #    | Decision                                                                                                                                                                                                                                                                                                                                                                              | Source / reason                                                                                                                                                                    |
|------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| P-1  | B-07 runs as two sub-steps on one branch, each with its own contract + implementation prompt: **A** kernel (domain + Drift store + DB lifecycle, no UI), **B** feature switch (use case, UI, adapter, ARB).                                                                                                                                                                           | agent-routing "Too big if": more than one module.                                                                                                                                  |
| P-2  | Legacy Firestore wallet repository, datasource and their tests stay (dead code). `wallet_migration_service.dart` and its 2 tests are deleted in a `retire(B-07)` commit (G-3) **before** the first contract commit.                                                                                                                                                                   | R-04; deleting tests after a contract commit conflicted with Q13 (then open). Q13 answered by MSE doc 24: see P-22.                                                                                                              |
| P-3  | Strangler adapter: `walletControllerProvider` keeps its type (`List<WalletModel>`), fed by `WalletStore.watchActive()` mapped Drift `Wallet` → `WalletModel` (`isDefault: false`, `icon` from kind). Transactions feature files stay untouched.                                                                                                                                       | Research R2.                                                                                                                                                                       |
| P-4  | The create sheet does not pre-select currency or kind. AC-03.2 then covers all four fields.                                                                                                                                                                                                                                                                                           | Research R6, owner.                                                                                                                                                                |
| P-5  | `WalletName` value object (`lib/domain/wallets`, `dart:core` only): trim → empty → length ≤ 50 **code points** (`runes.length`) → stored trimmed. No `maxLength` on the `TextField`: Flutter counts grapheme clusters, the domain counts code points; the domain error is the single authority.                                                                                       | MSE 23 Q20; AC-03.9 (S-1).                                                                                                                                                         |
| P-6  | Trim before the empty, length and uniqueness checks (I-11 "compared after trim, case-insensitive"). Inner spaces and Arabic letter variants are not normalized (accepted limit).                                                                                                                                                                                                      | MSE 23 Q20.                                                                                                                                                                        |
| P-7  | MSG-16 = `unknownError` (no new key). `lib/core/l10n/message_id.dart`: `enum MessageId { msg16 }` + `String messageText(AppLocalizations, MessageId)`; tests assert `MessageId.msg16`. The exception goes to the debug log only (no amount, no uid).                                                                                                                                  | MSE 23 Q19; 04 §7 S6.                                                                                                                                                              |
| P-8  | `wallets_overview_view.dart:70` `onTap` (edit) is removed; `showAddWalletSheet`/`AddWalletSheet` lose the `wallet` parameter. Delete existed only in edit mode, so it disappears with it.                                                                                                                                                                                             | G4 [D]; MSE 22 Q16.                                                                                                                                                                |
| P-9  | I-23: `Wallet` has only `final` fields and no `copyWith`. **No test in B-07**: a test cannot assert that an API is missing. The I-23 test moves to B-14 with the edit path.                                                                                                                                                                                                           | Deviation from MSE 22 Q16 row 2.                                                                                                                                                   |
| P-10 | `databaseProvider` in `lib/core/providers/` (DI wiring, 04 §3) watches `authStateChangesProvider` (core). `FutureProvider<AppDatabase?>`; null uid → `null`. `lib/main.dart` is not edited. Amended by A2 review R2-1.                                                                                                                                                                                       | MSE 22 Q18. Avoids a core → feature import.                                                                                                                                        |
| P-11 | Riverpod `onDispose` cannot await. Close goes through a per-path registry of pending closes: `open(path)` awaits the pending close of the same path first.                                                                                                                                                                                                                            | Correction to MSE 22 Q18 ("`await db.close()` in `ref.onDispose`"): sign-out → sign-in with the same uid would otherwise open a second connection to a file that is still closing. |
| P-12 | **Dropped** (owner 2026-12-02, D1). `buildWalletsOverview` is not changed in B-07: opening enters only the balance, and `WalletsOverview` exposes no income. Converting opening as a separate term could change the displayed balance by rounding. BR-04 risk moves to the SQL aggregate (R-01) in B-09. | P-23 research [D]. |
| P-13 | Stream errors from `watchActive()`, including `CorruptStoredValueException`, show MSG-16 in presentation. No domain failure type in B-07.                                                                                                                                                                                                                                             | Q2c stays open (non-blocking).                                                                                                                                                     |
| P-14 | Uniqueness check and insert run in the same `UnitOfWork.run`. The Save button is disabled while the save is pending.                                                                                                                                                                                                                                                                  | Double tap: the second run sees the first row → AC-03.5. ADR-0010/12 allows local reads inside `run`.                                                                              |
| P-15 | Case-insensitive comparison in Dart (`toLowerCase()`), not SQL `lower()`.                                                                                                                                                                                                                                                                                                             | SQLite `lower()` folds ASCII only.                                                                                                                                                 |
| P-16 | Wallet id: 20 chars `[A-Za-z0-9]` from `Random.secure()` (the Firestore auto-id format), provided as `walletIdProvider` (`String Function()`) in `lib/core/providers`. No new package, no new port.                                                                                                                                                                                   | G1: no `uuid` in pubspec [D]. Rules v1 accept `walletId` ≤ 100 chars [D].                                                                                                          |
| P-17 | Leading `-` after trim → `negative` (AC-03.6), checked before `parseMoney`; `-0` is negative. Other `parseMoney` errors pass through (`empty`, `malformed`, `tooManyDecimals`, `aboveMaximum`).                                                                                                                                                                                       | G6: `parseMoney` has no negative error [D].                                                                                                                                        |
| P-18 | `databaseProvider` watches `authStateChangesProvider.select((s) => s.value?.uid)`: a token refresh with the same uid does not reopen; while auth loads, waits for the first emission; null uid → `null`; auth error → `AsyncError` (review R2-1, owner accepted).                                                                                                                                                                                                               | G7: `StreamProvider<User?>` [D].                                                                                                                                                   |
| P-19 | `lib/data/time/system_clock.dart`: `SystemClock implements Clock` (constructor takes `DateTime Function()`; `localToday()` = local calendar date, no UTC conversion). `domainClockProvider = Provider<Clock>` in `lib/core/providers/clock_provider.dart`, built on the existing `clockProvider` so tests keep one injection point. Sub-step A.                                       | G9 [D]: no `implements Clock` in `lib`; 04 §4 Clock adapter = system clock.                                                                                                        |
| P-20 | Domain layout: `wallet.dart` (WalletKind, WalletStatus, WalletName, WalletNameResult, WalletNameError {empty, tooLong}, Wallet), `new_wallet_validation.dart` (WalletField, WalletFieldError, NewWalletValidation, validateNewWallet; maps WalletNameError 1:1), `wallet_store.dart` (port only). Sub-step A split into A1 (domain) and A2 (data + core), each with its own contract. | Owner 2026-12-01: 1-line files; import cycle wallet_name ↔ new_wallet_validation in the rejected pro run.                                                                          |
| P-21 | Sub-step B splits into B1 (create-wallet use case + MessageId; no existing test touched) and B2 (controller adapter P-3, create-only sheet P-4/P-5/P-8, overview onTap removal, wallet_type_label, flow widget test, retire/rewrite of legacy tests).                                                                                                                                 | Owner 2026-12-02.                                                                                                                                                                  |
| P-22 | Legacy tests broken by B2 follow the inventory table "Legacy tests (B2)"; it replaces "Existing tests changed in the B contract commit".                                                                                                                                                                                                                                              | Owner 2026-12-02; Q13: MSE doc 24 (G-10).                                                                                                                                          |
| P-23 | AC-03.4 = characterization test on `dashboardControllerProvider` (Home "Total Income"): a wallet with opening 500 and no transactions → `incomeMinor` 0. Passes on arrival; goes in the B2b contract commit. Research [D]: Home, Transactions (`period_totals_provider`) and Analytics compute income from transactions only (`calculateTotals`), none imports `wallets`. | Owner 2026-12-02 (D1 = A); characterization precedent MSE doc 21 P7. |
| P-24 | CreateWalletResult = WalletCreated(id) \| WalletRejected(errors) (plan step 7 said Created / Invalid).                                                                                                                                                                                                                                                                                | Owner 2026-12-02.                                                                                                                                                                  |
| P-25 | The P-3 adapter maps `openingBalance` 0 → `WalletModel.openingBalanceMinor: null`, any other value → its minor units. Keeps `add_transaction_bottom_sheet.dart:165` (`walletHasHistory`) behavior: a new wallet with opening 0 and no income does not block the first expense. Covered by a B2b adapter test. | Owner 2026-12-02 (D2 = A); finding F-P23-2. Proper fix: US-05 AC-05.6. |
| P-26 | The create sheet drops the icon picker: domain `Wallet` has no icon; the icon comes from the kind (P-3 adapter). | Owner 2026-12-03 (D3); B2a inventory review. |
| P-27 | Save is enabled whenever no save is pending (P-14). On tap the sheet calls the use case; `WalletRejected(errors)` shows one error under each listed field. The legacy live checks (`isFormValid`, duplicate highlight while typing, `maxLength: 50`) are removed. | Owner 2026-12-03 (D6 = A); AC-03.2 "when the owner saves". |
| P-28 | Field-error text: `String walletFieldErrorText(AppLocalizations, WalletFieldError)` in `lib/features/wallets/presentation/utils/wallet_field_error_text.dart`, exhaustive switch: `empty` → `walletFieldRequired`, `tooLong` → `walletNameTooLong`, `duplicateName` → `walletNameExists` (existing), `negative` → `amountNegative`, `malformed` → `invalidAmount` (existing), `tooManyDecimals` → `amountTooManyDecimals`, `aboveMaximum` → `amountAboveMaximum`. New ARB keys (en / ar): `walletFieldRequired` "This field is required" / "هذا الحقل مطلوب"; `walletNameTooLong` "Name is too long" / "الاسم طويل جدًا"; `amountNegative` "Amount cannot be negative" / "لا يمكن أن يكون المبلغ سالبًا"; `amountTooManyDecimals` "Too many decimal places for this currency" / "عدد المنازل العشرية أكبر مما تسمح به العملة"; `amountAboveMaximum` "Amount is too large" / "المبلغ كبير جدًا". `openingBalanceLabel` drops "(OPTIONAL)" / "(اختياري)". No number inside an ARB string (BR-30). Kind and currency chip groups show the error as a `Text` under the group. ARB + `flutter gen-l10n` (owner) go in the B2b contract commit. Replaces step 13 "No ARB change". | Owner 2026-12-03 (D7 = A); AC-03.2 balance required. Wording proposed by reviewer, owner may change before the contract commit. |
| P-29 | New sub-step **B3** "wallet balance in its currency" (own contract + implementation): `WalletBalance` gains the wallet currency and a wallet-currency balance (opening + income − expense in that currency, no conversion); `WalletBalanceTile` shows it; `balanceMinor` (converted) and `totalMinor` stay unchanged. Amends P-12 for B3 only (additive field; the rounding concern of P-12 concerns the converted balance, which does not change). The AC-03.1 flow test moves to the B3 contract. | Owner 2026-12-03 (D8 = A′); `wallets_overview_view.dart` passes `overview.currency` (app currency) [D]; AC-10.5 "each wallet balance is still shown in its own currency". |
| P-30 | `createWalletUseCaseProvider = FutureProvider.autoDispose<CreateWalletUseCase>` in `lib/features/wallets/presentation/state/create_wallet_provider.dart`, built from `unitOfWorkProvider`, `walletStoreProvider`, `domainClockProvider`, `walletIdProvider`. Stub in the B2b contract. Widget tests override `databaseProvider` with an in-memory `AppDatabase`, or `walletStoreProvider` with a fake (throwing / pending `create`); the use case is never mocked. | Owner 2026-12-03 (D9 = A). |
| P-31 | `WalletController` keeps only `build()`: `addWallet`, `updateWallet`, `deleteWallet` are removed (`git grep` 2026-12-03 [D]: their only callers are in `add_wallet_sheet.dart`). Class and provider type stay `AutoDisposeStreamNotifier<List<WalletModel>>` / `walletControllerProvider`: 4 read-only test files subclass it and override `build()` (`transaction_details_test`, `add_transaction_bottom_sheet_test`, `wallets_overview_provider_test`, `wallets_overview_view_test`). Signed out (`walletStoreProvider` throws) → `AsyncError`; tests do not assert the error type (P-13 shows MSG-16). | Owner 2026-12-03 (D10 = A). |
| P-32 | `wallet_type_label.dart` adds `walletKindLabel(AppLocalizations, WalletKind)`; `walletTypeLabel(…, WalletType)` stays (used by `wallets_overview_view.dart:58` with `WalletModel.type`). The sheet works on `WalletKind` and `CurrencyCode`; currency chips map `AppCurrency` ↔ `CurrencyCode` by `isoCode`; no pre-selection from `currencyControllerProvider` (P-4). | Reviewer 2026-12-03 (constraint, no product effect). |

### Steps

**Step 0 — `retire(B-07): remove wallet seeding (C-20, R-04)`** (before any contract; gate green)
- Delete `lib/features/wallets/data/services/wallet_migration_service.dart`, `test/features/wallets/data/services/wallet_migration_service_test.dart`, `wallet_migration_service_type_test.dart`.
- `wallet_controller.dart`: remove the `walletMigrationRunProvider` call (lines 6, 25–30).
- `wallet_controller_test.dart`: remove the migration mocks/tests only.
- `test/architecture/boundaries_test.dart`: remove the exemption lines 12, 21.

**Sub-step A — kernel** (contract → implementation)
1. In `lib/domain/wallets/wallet.dart` (P-20): `enum WalletKind { cash, eWallet, bank }` (I-24).
2. `lib/domain/wallets/wallet.dart`: `Wallet` (id, name, kind, openingBalance `Money` (currency = `openingBalance.currency`), status `WalletStatus {active, archived}`, createdOn `LocalDate`, hasTransactions). Final fields, no `copyWith` (P-9).
3. In `lib/domain/wallets/wallet.dart` (P-20): `WalletName.parse(String)` → trimmed value or `empty` / `tooLong` (P-5, P-6).
   3b. `lib/domain/wallets/new_wallet_validation.dart`: `validateNewWallet({String? name, WalletKind? kind, CurrencyCode? currency, String? openingBalanceText, required Iterable<String> activeNames})` → `NewWalletValidation` = `ValidNewWallet(name, kind, openingBalance)` | `InvalidNewWallet(Map<WalletField, WalletFieldError>)`. Reuses `parseMoney` (BR-01) after P-17. Errors: `empty`, `tooLong`, `duplicateName`, `negative`, `malformed`, `tooManyDecimals`, `aboveMaximum`.
4. `lib/domain/wallets/wallet_store.dart` (port, ADR-0001 list): `Stream<List<Wallet>> watchActive()`, `Future<List<String>> activeNames()`, `Future<void> create(Wallet wallet)` (inside `run` only).
5. `lib/data/drift/drift_wallet_store.dart`: implements `WalletStore`; `Wallet` ↔ `WalletDto` mapping; `create` delegates to `WalletsWriter.create` (outbox row, ADR-0010/5).
6. `lib/core/providers/database_providers.dart`: `databaseProvider` (P-10, P-11, P-18), `unitOfWorkProvider`, `walletStoreProvider`, `walletIdProvider` (P-16); the directory comes from an overridable `appSupportDirProvider` (`path_provider`, already a direct dependency [D]; tests use a temp dir).

**Sub-step B — feature switch** (contract → implementation)
7. `lib/features/wallets/domain/usecases/create_wallet_usecase.dart`: inside `uow.run`, read `activeNames` → `validateNewWallet` → `store.create`. Returns `CreateWalletResult` = `WalletCreated(id)` | `WalletRejected(errors)` (P-24). Unexpected exceptions propagate. Id from `walletIdProvider` (P-16); `createdOn` from `Clock` (`lib/domain/time/clock.dart` [D]; API per G9).
8. `wallet_controller.dart`: watch `walletStoreProvider.watchActive()` and map to `WalletModel` (P-3).
9. `add_wallet_sheet.dart`: create only (P-8); create path → `createWalletUseCaseProvider` (P-30); field errors from `WalletRejected` via `walletFieldErrorText` (P-28); Save enabled unless pending (P-27, P-14); no pre-selection (P-4, P-32); no icon picker (P-26); legacy `<= 50` check and duplicate check removed (moved to the domain, P-5); unexpected error → `messageText(loc, MessageId.msg16)` (P-7).
10. `wallets_overview_view.dart`: remove the edit `onTap` (P-8).
11. ~~`build_wallets_overview_usecase.dart`: P-12~~ dropped (P-12).
12. `wallet_type_label.dart`: add `walletKindLabel` (P-32).
13. `lib/core/l10n/message_id.dart`: P-7. ARB change per P-28.
14. `create_wallet_provider.dart` (P-30); `wallet_field_error_text.dart` + ARB keys (P-28).

**Sub-step B3 — balance in its currency** (contract → implementation, P-29)
15. `wallets_overview.dart`: `WalletBalance` gains wallet currency + wallet-currency balance.
16. `build_wallets_overview_usecase.dart`: compute it without conversion.
17. `wallet_balance_tile.dart` / `wallets_overview_view.dart`: show it.

### Files

| Sub-step | May edit / create                                                                                                                                                                                                                                                                                                                                                  |
|----------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 0        | the 6 files in Step 0 (3 deleted)                                                                                                                                                                                                                                                                                                                                  |
| A        | `lib/domain/wallets/{wallet,new_wallet_validation,wallet_store}.dart`, `lib/data/drift/drift_wallet_store.dart`, `lib/core/providers/database_providers.dart`, `lib/data/time/system_clock.dart`, `lib/core/providers/clock_provider.dart`                                                                                                   |
| B        | `lib/features/wallets/domain/usecases/create_wallet_usecase.dart`, `lib/features/wallets/presentation/state/{wallet_controller,create_wallet_provider}.dart`, `lib/features/wallets/presentation/widgets/{add_wallet_sheet,wallets_overview_view}.dart`, `lib/features/wallets/presentation/utils/{wallet_type_label,wallet_field_error_text}.dart`, `lib/core/l10n/message_id.dart`, `lib/l10n/intl_{en,ar}.arb` + generated `lib/l10n/app_localizations*.dart` (owner runs `flutter gen-l10n`) |
| B3       | `lib/features/wallets/domain/models/wallets_overview.dart`, `lib/features/wallets/domain/usecases/build_wallets_overview_usecase.dart`, `lib/features/wallets/presentation/widgets/{wallet_balance_tile,wallets_overview_view}.dart` |
| Never    | `lib/main.dart`, `pubspec.*`, `lib/features/transactions/**`, Firestore wallet files (P-2), `firestore.rules`                                                                                                                                                                                                                                                      |

### AC → test map

| ID          | Test file                                                               | Sub-step | Assertion                                                                                                                                       |
|-------------|-------------------------------------------------------------------------|----------|-------------------------------------------------------------------------------------------------------------------------------------------------|
| AC-03.1     | `test/data/drift/drift_wallet_store_test.dart`                          | A        | create in `run` → `watchActive` emits the wallet, `Money(50000, ILS)`; one outbox row                                                           |
| AC-03.1     | `test/features/wallets/create_wallet_flow_test.dart` (widget)           | B3       | JOD wallet, app currency USD: fill 4 fields, save → the list shows the wallet with its balance formatted in JOD                                 |
| AC-03.1     | `add_wallet_sheet_test.dart` (rewrite of #16)                           | B2       | valid 4 fields, Save → store holds one wallet (trimmed name, kind, `Money`); sheet closes                                                       |
| AC-03.2     | `add_wallet_sheet_test.dart` (rewrite of #14, "empty balance")          | B2       | all empty, Save → `walletFieldRequired` under 4 fields, 0 rows; only balance empty → error under balance only                                  |
| AC-03.3/5/6 | `add_wallet_sheet_test.dart` (rewrites)                                 | B2       | JOD `1.2345` → `amountTooManyDecimals`; active "Cash" + " cAsH " → `walletNameExists`; `-5` → `amountNegative`; `12.345.67` → `invalidAmount` |
| P-28        | `test/features/wallets/presentation/utils/wallet_field_error_text_test.dart` | B2  | every `WalletFieldError` → its ARB text (en, ar)                                                                                                |
| P-14/P-27   | `add_wallet_sheet_test.dart`                                            | B2       | Save enabled with empty fields; `create` pending → Save disabled until it completes                                                            |
| P-26        | `add_wallet_sheet_test.dart`                                            | B2       | no `WalletIconSelector` in the sheet                                                                                                            |
| AC-03.2     | `test/domain/wallets/new_wallet_validation_test.dart`                   | A        | each of name / kind / currency / balance empty → that field `empty`; all empty → 4 errors; whitespace name (incl. U+00A0) → `empty`             |
| AC-03.9     | `test/domain/wallets/wallet_name_test.dart`                             | A        | 50 code points valid; 51 invalid; 50 incl. one emoji (2 UTF-16 units) valid; `' Cash '` stored as `'Cash'`; 50 chars + surrounding spaces valid |
| AC-03.2     | `test/features/wallets/domain/usecases/create_wallet_usecase_test.dart` | B1       | `WalletRejected` → 0 wallet rows, 0 outbox rows (in-memory Drift)                                                                                      |
| AC-03.3     | `new_wallet_validation_test.dart`                                       | A        | JOD `1.2345` → `tooManyDecimals`; JOD `1.234` valid                                                                                             |
| AC-03.4     | `test/features/dashboard/…` (P-23, characterization)                    | B2       | wallet opening 500, no transactions → `dashboardControllerProvider` `incomeMinor` 0                                                                                            |
| AC-03.5     | `new_wallet_validation_test.dart`                                       | A        | active "Cash" + new "cASH " → `duplicateName`; archived "Cash" + new "Cash" → valid                                                             |
| AC-03.5     | `create_wallet_usecase_test.dart`                                       | B1       | two sequential creates "Cash" / "cash" → second `WalletRejected`, 1 row                                                                                |
| AC-03.6     | `new_wallet_validation_test.dart`                                       | A        | `-1`, `-0`, ` -5` → `negative`; `0` valid                                                                                                       |
| MSG-16      | `test/core/l10n/message_id_test.dart`                                   | B1       | `messageText(en, MessageId.msg16) == loc.unknownError` (en, ar)                                                                                 |
| MSG-16      | `add_wallet_sheet_test.dart` (rewrite of #17)                           | B2       | store `create` throws → sheet stays open, SnackBar shows `messageText(loc, MessageId.msg16)`; the exception text is not shown (moved from the flow test, P-29) |
| P-25        | `wallet_controller_test.dart` (adapter)                                 | B2       | opening 0 → `openingBalanceMinor` null; opening 150 → 150 |
| P-31        | `wallet_controller_test.dart`                                           | B2       | store-fed: emits mapped `WalletModel` (kind → type/icon); signed out → `AsyncError` (type not asserted) |
| P-14        | `create_wallet_usecase_test.dart`                                       | B1       | two concurrent creates "Cash" / "cash" → one `WalletCreated`, one `WalletRejected(duplicateName)`, 1 row |
| Q18         | `test/core/providers/database_providers_test.dart`                      | A        | uid A → B: A closed, B's file opened; after sign-out a write throws; the file still exists; same-uid re-sign-in waits for the pending close     |
| 04 §4 Clock | `test/data/time/system_clock_test.dart`                                 | A        | now = local 23:30 on 2026-11-30 → `LocalDate(2026, 11, 30)` (no UTC shift)                                                                      |

### Legacy tests (B2)

Counts verified against the files 2026-12-03 [D] (the earlier table said 14 / ~6).

| Test file | Tests | Breaks because | Action / commit |
|---|---|---|---|
| `wallet_edit_sheet_test.dart` | #8, #10–#18, #21 (edit/delete), #20 (icon picker) — 12 | P-8; P-26 | delete → B2a; also its 3 imports left unused (`color_manager`, `wallet_exception`, `app_currency`) |
| `wallet_edit_sheet_test.dart` | #19 (no `0/50` counter, `WALLET NAME`, close icon) — 1 | harness passes `wallet:` (P-8) | move into `add_wallet_sheet_test.dart` without `wallet:`; delete the file → B2b |
| `wallets_overview_view_test.dart` | #9, #11 — 2 | edit `onTap` removed (P-8) | delete → B2a; #10 stays |
| `add_wallet_sheet_test.dart` | "edit sheet enables Save when only the type changes", "edit mode changing only the opening balance enables Save", "in edit mode … clearing the balance field …" — 3 | P-8 | delete → B2a |
| `add_wallet_sheet_test.dart` | harness `walletToEdit` / `wallet: walletToEdit` → real `ProviderScope` (P-30); #14 → AC-03.2; #15 → AC-03.5; #16 → AC-03.1 sheet level; #17 → MSG-16; "saves the selected type" → `WalletKind.bank`; "12.345 JOD" → `Money(12345, jod)` + AC-03.3; "empty balance field saves nulls" → AC-03.2 balance required; "invalid balance text keeps Save disabled" → `invalidAmount` / `amountNegative` after Save (P-27); new: P-14 pending, P-26 no icon picker | P-8 harness; P-4, P-5, P-27, P-28; use case replaces `addWallet` | rewrite → B2b |
| `wallet_controller_test.dart` | updateWallet ×2, deleteWallet ×2 — 4 | P-8 | delete → B2a |
| `wallet_controller_test.dart` | emits, notAuthenticated — 2 | P-3 store-fed | rewrite → B2b (P-25, P-31) |
| `wallet_controller_test.dart` | addWallet — 1 | P-31 (`addWallet` removed) | delete → B2b contract commit (G-10) |
| `transaction_details_test`, `add_transaction_bottom_sheet_test`, `wallets_overview_provider_test`, `wallets_overview_view_test` | subclass `WalletController`, override `build()` | — | unchanged; constraint P-31 |
| `build_wallets_overview_usecase_test.dart` #17–#20 | — | assert `balanceMinor` only | unchanged |

B2a total: 21 deletions → expected suite 585 pass (code still present, C3).
B2b: `create_wallet_flow_test.dart` is not created (AC-03.1 flow → B3, MSG-16 → `add_wallet_sheet_test` #17).

### Exemplars
- A: `test/data/drift/unit_of_work_test.dart` (`openInMemory`, `DriftUnitOfWork`, `tearDown` close).
- B: `test/features/settings/settings_screen_test.dart` (`createTestWidget`, provider overrides, localizations).

### Diff estimate [I]
| Sub-step | lib | test |
|---|---|---|
| 0 | −100 | −230 |
| A | +250 | +300 |
| B | +250 / −200 | +350 / −200 |
| B3 | +40 | +60 |

### Verified facts (2026-11-30)
| # | Result | Used in |
|---|---|---|
| G1 | no `uuid` | P-16 |
| G2 | `path_provider: ^2.1.6` direct | step 6 |
| G3 | `lib/domain/time/clock.dart` `abstract interface class Clock` | step 7 |
| G4 | edit = `wallets_overview_view.dart:70`; create = `wallets_screen.dart:22` | P-8 |
| G5 | test 3: `lib/data` ↛ `lib/features`; test 5: `lib/domain|data|core` ↛ legacy paths (`lib/features/*/domain|data`). `lib/core/providers` → `lib/data` allowed | A |
| G6 | `AmountError`: `empty`, `malformed`, `tooManyDecimals`, `aboveMaximum`; no negative | P-17 |
| G7 | `StreamProvider<User?>` | P-18 |
| G8 | `parse_money.dart`: no Arabic-Indic digit, `٫` or `replaceAll` handling found [D, regex search]. Inference: `٥٠٠` → `malformed` [I]. Not blocking B-07 (kernel behavior, same for every amount field) → MSE Q21 | Q21 |
| G9 | `Clock.localToday()` → `LocalDate` [D]; `createdOn = clock.localToday()` | step 7 |
| S-1 | Owner confirmed 2026-11-30: new US-03 AC = **AC-03.9**; I-11 wording; M-11 → `MSG-01..16` | AC map |

### Carried questions
| # | Item |
|---|---|
| Q21 (MSE) | Must amount input accept Arabic-Indic digits and `٫` (ar locale, BR-30..BR-32)? If yes: one change in `parseMoney`, covering AC-03.x, AC-05.4 and every amount field |
| Q2c, Q14, Q15 | unchanged |
| Q13 | Answered by MSE doc 24 (G-10 wins): P-22 |
| B-09 | BR-04 test on the SQL wallet-balance aggregate (R-01): opening counted in balance, never in income totals (P-12 dropped) |
| US-05 | `walletHasHistory` (`add_transaction_bottom_sheet.dart:165`) depends on `openingBalanceMinor != null`; P-25 is a stopgap until AC-05.6 |

### RQ-1: Legacy wallet path

Files under `lib/features/wallets` and their B-07 treatment:
1. `lib/features/wallets/data/datasources/wallet_remote_datasource.dart` (74 lines): Direct Firestore CRUD & stream on `users/{userId}/wallets`. **Replaced** for writes/reads by B-07 (reads move to Drift `AppDatabase.wallets`, writes move to `WalletsWriter` inside `UnitOfWork`).
2. `lib/features/wallets/data/repositories/firestore_wallet_repository.dart` (140 lines): Legacy `WalletRepository` implementation for Firestore. **Replaced** by new B-07 repository implementation / `WalletStore` adapter in `lib/data/drift` writing to Drift via `WalletsWriter`.
3. `lib/features/wallets/data/services/wallet_migration_service.dart` (94 lines): First-launch seeding of Cash, Bank Account, PayPal, Other to Firestore. **Removed** (Gap C-20: no wallet seeding after sign-up).
4. `lib/features/wallets/domain/models/wallet_model.dart` (40 lines): Freezed model for wallet. **Replaced** by pure Dart domain entity `Wallet` in `lib/domain/wallets/` and Drift DTO `WalletDto`.
5. `lib/features/wallets/domain/models/wallets_overview.dart` (26 lines): View model for wallet overview. **Adapted** / **Replaced** for new presentation state.
6. `lib/features/wallets/domain/repositories/wallet_repository.dart` (11 lines): Legacy repository interface. **Replaced** by domain port `WalletStore` in `lib/domain/wallets/` (Q2a decision).
7. `lib/features/wallets/domain/usecases/build_wallets_overview_usecase.dart` (118 lines): Computes overview and totals in memory. **Adapted** / **Replaced** to use domain entities / SQL aggregates.
8. `lib/features/wallets/domain/usecases/check_sufficient_balance_usecase.dart` (48 lines): Checks wallet balance for transaction. **Leaves** (used by transactions feature until transactions are rebuilt).
9. `lib/features/wallets/domain/usecases/wallet_has_transactions.dart` (9 lines): In-memory transaction check for wallet. **Replaced** by `hasTransactions` on `Wallet` entity / SQL check (`WalletDto.hasTransactions`).
10. `lib/features/wallets/presentation/screens/wallets_screen.dart` (35 lines): Screen widget displaying wallet list and add FAB. **Adapted** to watch new Drift stream / use case.
11. `lib/features/wallets/presentation/state/wallet_controller.dart` (64 lines): `StreamNotifier` managing wallets and migration. **Replaced** / **Adapted** to invoke B-07 use case and watch Drift store without migration.
12. `lib/features/wallets/presentation/state/wallets_overview_provider.dart` (50 lines): Riverpod provider building `WalletsOverview`. **Adapted** / **Replaced** to watch Drift data.
13. `lib/features/wallets/presentation/utils/wallet_display_name.dart` (20 lines): Localizes default wallets by string ID. **Replaced** / **Removed** for default wallets (no default wallets in B-07; custom user names stored directly).
14. `lib/features/wallets/presentation/utils/wallet_icon.dart` (36 lines): Maps icon names to `IconData`. **Leaves** / **Kept** for UI widget usage.
15. `lib/features/wallets/presentation/utils/wallet_type_label.dart` (14 lines): Maps `WalletType` to localized labels. **Adapted** to domain `WalletKind` (`cash`, `eWallet`, `bank`).
16. `lib/features/wallets/presentation/widgets/add_wallet_sheet.dart` (425 lines): Form sheet for add/edit. **Adapted** to invoke `CreateWalletUseCase` / `WalletStore`.
17. `lib/features/wallets/presentation/widgets/wallet_balance_tile.dart` (67 lines): Wallet item list tile. **Leaves** / **Kept** for rendering list items.
18. `lib/features/wallets/presentation/widgets/wallet_icon_selector.dart` (53 lines): Icon picker grid. **Leaves** / **Kept** for UI icon selection.
19. `lib/features/wallets/presentation/widgets/wallets_overview_view.dart` (91 lines): Overview view body. **Adapted** for new state.
20. `lib/features/wallets/presentation/widgets/wallets_skeleton.dart` (59 lines): Loading UI. **Leaves** / **Kept**.
21. `lib/features/wallets/presentation/widgets/wallets_total_card.dart` (55 lines): Net worth total card. **Leaves** / **Adapted**.

Files outside `lib/features/wallets` that import it (verified via `test/architecture/cross_feature_baseline.txt` and `grep`):
- `lib/core/routing/main_shell_route.dart`: line 8 imports `wallets_screen.dart`. **Leaves** (route stays pointing to `WalletsScreen`).
- `lib/features/transactions/presentation/screens/transaction_details.dart`: lines 5, 6, 8 import `wallet_model.dart`, `wallet_controller.dart`, `wallet_display_name.dart`. **Leaves** / **Adapts** imports as legacy transactions feature is still in place.
- `lib/features/transactions/presentation/widgets/add_transaction_bottom_sheet.dart`: lines 18, 19, 20 import `check_sufficient_balance_usecase.dart`, `wallet_controller.dart`, `wallets_overview_provider.dart`. **Adapts** to consume wallets from new store/provider.
- `lib/features/transactions/presentation/widgets/wallet_selector.dart`: lines 1, 2 import `wallet_model.dart`, `wallet_display_name.dart`. **Leaves** / **Adapts** to new wallet model/provider.

### RQ-2: Read path

1. **Current read path**:
   - `WalletsScreen` ([wallets_screen.dart:18](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/screens/wallets_screen.dart#L18)) watches `walletsOverviewProvider` ([wallets_overview_provider.dart:10](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/state/wallets_overview_provider.dart#L10)).
   - `walletsOverviewProvider` watches `walletControllerProvider` ([wallets_overview_provider.dart:12](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/state/wallets_overview_provider.dart#L12)) and `transactionControllerProvider`.
   - `WalletController.build()` ([wallet_controller.dart:32](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/state/wallet_controller.dart#L32)) yields `walletRepositoryProvider.getWalletsStream()`.
   - `FirestoreWalletRepository.getWalletsStream()` ([firestore_wallet_repository.dart:141](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/data/repositories/firestore_wallet_repository.dart#L141)) watches `WalletRemoteDataSource.watchAll()` ([wallet_remote_datasource.dart:66](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/data/datasources/wallet_remote_datasource.dart#L66)) listening to Firestore collection `users/{userId}/wallets`.

2. **Required changes for AC-03.1**:
   - Data source changes from Firestore (`WalletRemoteDataSource.watchAll()`) to Drift database table `wallets` (via SQL/Drift select stream on `AppDatabase.wallets` or `WalletStore.watchWallets()`).
   - `WalletController` (or new Riverpod provider watching wallets) watches the Drift wallet stream (exposed via `WalletStore` or domain use case).
   - `WalletMigrationService` (`walletMigrationRunProvider` call in [wallet_controller.dart:25-30](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/state/wallet_controller.dart#L25-L30)) is removed per Gap C-20 (no wallet seeding).
   - When a wallet is created via `UnitOfWork` and written by `WalletsWriter.create()`, Drift updates the stream and `WalletsScreen` displays the new wallet immediately without a network round-trip (AC-03.1).

### RQ-3: Drift side

- **Drift `Wallets` table schema (v1)** ([tables.dart:6-19](file:///D:/D_StudioProjects/fin_track_ai/lib/data/drift/tables.dart#L6-L19)):
  - `id`: `TextColumn` (primary key)
  - `name`: `TextColumn`
  - `kind`: `TextColumn` (`'cash'`, `'eWallet'`, `'bank'`)
  - `currency`: `TextColumn` (`'ILS'`, `'USD'`, `'JOD'`)
  - `openingBalanceMinor`: `IntColumn` (integer minor units)
  - `status`: `TextColumn` (`'active'`, `'archived'`)
  - `createdOn`: `TextColumn` (mapped via `LocalDateConverter`)
  - `hasTransactions`: `BoolColumn` (default `false`)
  - `deleted`: `BoolColumn` (default `false`)
  - `serverUpdatedAt`: `IntColumn` (nullable)
- **US-03 required fields**: Name, kind (cash/e-wallet/bank), currency (ILS/USD/JOD), opening balance minor units (int >= 0), active/archived status.
- **Comparison**: All 5 fields required by US-03 are present in schema v1.
- **Gap / Schema change**: None. Schema v1 fully supports US-03 without any schema changes.

### RQ-4: Wiring

- **Current state**: `AppDatabase` is instantiated via `DatabaseFactory` ([database_factory.dart:7,11](file:///D:/D_StudioProjects/fin_track_ai/lib/data/drift/database_factory.dart#L7-L11): `openInMemory()`, `openFile(File file)`). Today it is used ONLY in `test/data/` unit tests ([storage_types_test.dart:3](file:///D:/D_StudioProjects/fin_track_ai/test/data/drift/storage_types_test.dart#L3), [synced_writers_test.dart:4](file:///D:/D_StudioProjects/fin_track_ai/test/data/drift/synced_writers_test.dart#L4), [unit_of_work_test.dart:2](file:///D:/D_StudioProjects/fin_track_ai/test/data/drift/unit_of_work_test.dart#L2), [sync_paths_test.dart:2](file:///D:/D_StudioProjects/fin_track_ai/test/data/sync/sync_paths_test.dart#L2)).
- **Production code (`lib/`)**: `AppDatabase` is NOT created or exposed to Riverpod anywhere yet. [main.dart](file:///D:/D_StudioProjects/fin_track_ai/lib/main.dart) does not instantiate or provide `AppDatabase`.
- **Files that must change**: A Riverpod provider for `AppDatabase` and `UnitOfWork` must be introduced in `lib/data/drift` or `lib/core/providers`.
- **Database scope**: not decided in code. `DatabaseFactory.openFile(File)` takes a path; no caller in `lib/`. `03-domain` Scope rule makes the Owner the container but says nothing about the file. ASSUMPTION: one file per owner, removed on sign-out (AC-01.5, B-15). Decision needed (MSE Q18).
### RQ-5: Validation today

1. **Legacy sheet validation ([add_wallet_sheet.dart:58-96](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/widgets/add_wallet_sheet.dart#L58-L96))**:
   - **Name**: `trimmedName.isNotEmpty && trimmedName.length <= 50` ([add_wallet_sheet.dart:90-91](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/widgets/add_wallet_sheet.dart#L90-L91)).
   - **Duplicate name (AC-03.5)**: `isDuplicate` checks case-insensitively against active wallet names and localized default names ([add_wallet_sheet.dart:73-84](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/presentation/widgets/add_wallet_sheet.dart#L73-L84)).
   - **Opening balance (precision BR-01 & sign)**: Calls `parseMinorUnits(trimmedBalance, selectedCurrency.value)` ([money.dart:18](file:///D:/D_StudioProjects/fin_track_ai/lib/features/currency/domain/usecases/money.dart#L18)). Invalid if decimals exceed `AppCurrency.decimals`.
   - **Currency**: Picked via `AppChipSelector<AppCurrency>`, defaults to base currency or existing wallet currency.

2. **Domain rules in `lib/domain/`**:
   - **Existing**:
     - `CurrencyCode` (`ils`, `usd`, `jod` with precision 2, 2, 3) in [currency_code.dart](file:///D:/D_StudioProjects/fin_track_ai/lib/domain/money/currency_code.dart).
     - `Money` (`minorUnits: int`, `currency: CurrencyCode`) in [money.dart](file:///D:/D_StudioProjects/fin_track_ai/lib/domain/money/money.dart).
     - `parseMoney` / `ParseMoneyResult` / `AmountError` in [parse_money.dart](file:///D:/D_StudioProjects/fin_track_ai/lib/domain/money/parse_money.dart).
   - **Missing**:
     - `WalletKind` enum (`cash`, `eWallet`, `bank` — I-24) does not exist in `lib/domain/` yet.
     - `Wallet` domain entity does not exist in `lib/domain/` yet.
     - Wallet name uniqueness rule (I-11: active wallet names unique per owner, case-insensitive) does not exist in `lib/domain/` yet.
     - Wallet non-negative opening balance rule (I-18: `openingBalanceMinor >= 0`) does not exist as a domain check/rule in `lib/domain/` yet.

### RQ-6: AC-03.4

- **Income/expense totals computation today**:
  - `calculateTotals` ([calculate_totals_usecase.dart:18-35](file:///D:/D_StudioProjects/fin_track_ai/lib/features/transactions/domain/usecases/calculate_totals_usecase.dart#L18-L35)) sums `tx.amountMinor` strictly from transactions grouped by `TransactionType`. It does NOT read or include `openingBalanceMinor`.
  - `buildWalletsOverview` ([build_wallets_overview_usecase.dart:57-61](file:///D:/D_StudioProjects/fin_track_ai/lib/features/wallets/domain/usecases/build_wallets_overview_usecase.dart#L57-L61)) added `wallet.openingBalanceMinor` to `incomeMinor` when computing wallet balance.
- **AC-03.4 & BR-04 requirement**: Opening balance (e.g. 500) must NOT be counted as income in income totals. Rule R-01 defines wallet balance as `openingBalanceMinor + Σ income - Σ expense...`.

### RQ-7: C-20

- **Usages of `wallet_migration_service.dart`**:
  - `lib/features/wallets/presentation/state/wallet_controller.dart`: lines 6, 25-30 (invokes `walletMigrationRunProvider(user.uid)` in `WalletController.build()`).
  - `test/architecture/boundaries_test.dart`: lines 12, 21 (boundary exemption list).
  - `test/features/wallets/data/services/wallet_migration_service_test.dart`: direct unit tests for seeding.
  - `test/features/wallets/data/services/wallet_migration_service_type_test.dart`: direct unit tests for seeding types.
  - `test/features/wallets/presentation/state/wallet_controller_test.dart`: line 7 and tests mocking `walletMigrationRunProvider`.
- **What breaks if removed**:
  - `WalletController` stops seeding 4 default wallets (`Cash`, `Bank Account`, `PayPal`, `Other`) on first sign-up; new users start with an empty wallet list `[]` (matching AC-01.6 and Gap C-20).
  - Direct unit tests `wallet_migration_service_test.dart` and `wallet_migration_service_type_test.dart` will fail to compile and must be deleted (Gap R-04).
  - `wallet_controller_test.dart` tests asserting migration must be updated/replaced.

### RQ-8: C-08

- **Usages of `isDefault` on `WalletModel`**:
  - `lib/features/wallets/domain/models/wallet_model.dart`: line 25 (`isDefault` property).
  - `lib/features/wallets/data/services/wallet_migration_service.dart`: lines 28, 42, 50, 56, 62, 79 (seeding check and flag).
  - `lib/features/wallets/data/repositories/firestore_wallet_repository.dart`: line 107 & `wallet_remote_datasource.dart`: lines 57, 60 (delete guard).
  - `lib/features/wallets/domain/usecases/build_wallets_overview_usecase.dart`: lines 41-42 (sorting default wallet first).
  - `lib/features/wallets/presentation/utils/wallet_display_name.dart`: line 15 (localization check).
  - `lib/features/wallets/presentation/widgets/add_wallet_sheet.dart`: lines 146, 402 (sets `isDefault: false`; hides delete on edit if default).
  - `lib/features/transactions/presentation/widgets/add_transaction_bottom_sheet.dart`: line 84 (default wallet pre-selection).
- **Usages of `icon` on `WalletModel`**:
  - `lib/features/wallets/domain/models/wallet_model.dart`: line 24 (`icon` property).
  - `lib/features/wallets/presentation/utils/wallet_icon.dart`: lines 16-35 (`walletIconData`).
  - `lib/features/wallets/presentation/widgets/wallets_overview_view.dart`: line 57 & `add_wallet_sheet.dart`: lines 47, 118, 144.
- **How `walletDisplayName` localizes default wallets**:
  - In `lib/features/wallets/presentation/utils/wallet_display_name.dart:4-19`, it checks `wallet.id` against hardcoded string IDs (`'cash'`, `'bank'`, `'paypal'`, `'other'`) and if `wallet.name` equals the English name, returns the localized ARB string (`loc.defaultWalletName`, etc.).
  - **B-07 impact (Gap C-08)**: No default wallets are seeded (C-20). Custom names entered by the owner are stored directly and displayed as stored.

### RQ-9: Existing tests under test/features/wallets

Candidates for removal or replacement under Gap R-04 (removed behavior):
1. `test/features/wallets/data/services/wallet_migration_service_test.dart` (171 lines) & `wallet_migration_service_type_test.dart` (50 lines): **Removed** when `WalletMigrationService` is deleted (C-20).
2. `test/features/wallets/data/repositories/firestore_wallet_repository_test.dart` (171 lines), `firestore_wallet_repository_upsert_test.dart` (90 lines), `firestore_wallet_repository_write_test.dart` (181 lines): **Replaced** / **Removed** when legacy `FirestoreWalletRepository` is replaced by Drift `WalletStore`.
3. `test/features/wallets/domain/models/wallet_model_decode_test.dart` (42 lines): **Replaced** / **Removed** when legacy `WalletModel` is replaced by domain `Wallet` / `WalletDto`.
4. `test/features/wallets/presentation/utils/wallet_display_name_test.dart` (175 lines): **Replaced** / **Removed** when default wallet name localization is removed.
5. `test/features/wallets/presentation/state/wallet_controller_test.dart` (293 lines): **Replaced** / **Updated** when migration dependency is removed and Drift store is used.

### RQ-10: Errors and messages

- **Current error mapping**:
  - `add_wallet_sheet.dart:273`: `context.loc.walletNameExists` for duplicate name.
  - `add_wallet_sheet.dart:332`: `context.loc.invalidAmount` for invalid balance format/precision.
  - `add_wallet_sheet.dart:160`: `context.loc.walletHasTransactionsMessage(...)` when delete is blocked.
  - `add_wallet_sheet.dart:179,211`: `errorMessage(context, e)` ([error_message.dart:35-47](file:///D:/D_StudioProjects/fin_track_ai/lib/features/transactions/presentation/utils/error_message.dart#L35-L47)) maps `WalletException` types (`networkError`, `permissionDenied`, `notFound`, `invalidData`, `notAuthenticated`, `unknown`) to ARB keys (`networkRequestFailed`, `databaseError`, `sessionExpired`, `unknownError`).
  - No `error.toString()` is exposed to the user in the UI.
- **Spec v1.6 requirements (§3 Messages & AGENTS.md)**:
  - Unexpected errors must map to `MSG-16` (`msg16` / `somethingWentWrong`).
  - Form validation fields stay invalid and display validation error text per AC-03.2, AC-03.3, AC-03.5, AC-03.6.

### Open questions

1. **Q2c (carried from B-02)**: `CorruptStoredValueException` in `lib/data/drift` is thrown when reading a non-canonical stored date or corrupt value. Whether features need a domain-level failure type for this exception under `features -> domain <- data` layer rules remains open.
2. **AppDatabase instantiation and sign-out lifecycle**: Where to instantiate `AppDatabase` in Riverpod and how to handle database cleanup / re-creation on sign-out (AC-01.5, gap C-15) without editing `lib/main.dart` directly (as `lib/main.dart` is in the restricted edit list).
3. **Data continuity (MSE Q17)**: when the wallet read path moves to Drift, existing Firestore wallets are not shown (no pull/restore before B-15/B-18), and existing Firestore transactions keep old `walletId` values and appear as unassigned in `buildWalletsOverview`.