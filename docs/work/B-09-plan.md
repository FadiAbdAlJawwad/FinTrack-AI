# Implementation Plan — B-09 Income and expense (US-05)

Backlog: 05 §7 B-09 · Covers: C-03, C-05, C-07, C-21, C-26 · ACs: AC-05.1..AC-05.12 · Carried: OI-12, OI-14 (note), OI-26, OI-27, OI-28, OI-32, OI-36 · Scope source: MSE 31 · Owner approved: P-1..P-13, R3 2026-12-10 · Status: built (B09-1…B09-13c), closed 2026-12-14

## Research

### Sources
| Item        | Where                                                                                                          |
|-------------|----------------------------------------------------------------------------------------------------------------|
| Behavior    | 02 v1.9 US-05 (AC-05.1..AC-05.12); BR-01, BR-12, BR-30..BR-32; MSG-06, MSG-16                                  |
| Invariants  | 03 M2, I-01, I-02, I-09, I-10, I-13, I-14, I-20; R-01 balance, R-11 overdraft                                  |
| Persistence | ADR-0002, ADR-0007, ADR-0010/3–6, ADR-0013 (effective category); B-02-plan op table (transactions)             |
| Rules (v2)  | income/expense keys; note `(?s)^.{1,500}$` when present; first transaction needs wallet `hasTransactions` (G1) |
| Open items  | 05 §9 OI-12, OI-14, OI-26, OI-27, OI-28, OI-32, OI-36                                                          |

### Code facts (`44ab4da`) [D]
| #   | Fact                                                                                                                                                                                          | Effect                                              |
|-----|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------|
| 1   | `TransactionsWriter` has `saveTransfer` only; no income/expense write; no wallet `hasTransactions` update                                                                                     | B09-8 (OI-12)                                       |
| 2   | No domain `Transaction`, no `TransactionStore` port; `LocalDate`, `Clock.localToday()`, `Money`, `parseMoney` exist                                                                           | B09-1..B09-4                                        |
| 3   | Wallets read Drift (B-07); `transactionControllerProvider` streams Firestore and feeds 7 consumers: add sheet, details, filters (list), period totals, wallets overview, dashboard, analytics | P-4 read split                                      |
| 4   | Legacy `TransactionModel` carries enum `TransactionCategory` (6 values), `title`, `DateTime date`; custom categories cannot map to it                                                         | New list reads domain types, not `TransactionModel` |
| 5   | `voice_entry_screen.dart:105` opens `AddTransactionBottomSheet(prefillDraft:)`; `TransactionDraft.amount` is `double`, category enum                                                          | P-11 prefill mapping (MSE 31 Q3)                    |
| 6   | Add sheet edits via `updateTransaction` (line ~205); details deletes via Firestore repo (line ~77)                                                                                            | P-12 hide until B-11                                |
| 7   | `formatMoney` (`features/currency/presentation/utils/money_format.dart`) uses `NumberFormat.currency`; 7 call sites in 4 features                                                             | B09-5..B09-7 (OI-28)                                |
| 8   | `CorruptStoredValueException` lives in `lib/data/drift`; features may not import `lib/data`; `errorMessage` default branch = `loc.unknownError` (MSG-16)                                      | P-13                                                |
| 9   | No `test/support/` harness yet; no ARB month names; logging = `debugPrint` only                                                                                                               | B09-5 ARB months; P-13 log                          |
| 10  | Legacy `check_sufficient_balance_usecase.dart` blocks (C-21)                                                                                                                                  | Removed from the add path in B09-12                 |

## Plan

### Decisions
| ID   | Decision (owner approved 2026-12-10)                                                                                                                                                                                                                                                                                                                               |
|------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| P-1  | story = B-09                                                                                                                                                                                                                                                                                                                                                       |
| P-2  | branch `feat/b-09-income-expense`                                                                                                                                                                                                                                                                                                                                  |
| P-3  | `Transfer` domain type in B-10; balance SQL covers all kinds now; transfer branch tested with raw rows                                                                                                                                                                                                                                                             |
| P-4  | Read split: transactions list (filters) and wallet balances read Drift through `TransactionStore`; dashboard, analytics and period totals keep `transactionControllerProvider` (Firestore) until B-13/B-17 (OI-36)                                                                                                                                                 |
| P-5  | Domain: `sealed class Transaction` with `Income`, `Expense` (id, walletId, categoryId, `Money amount`, `LocalDate date`, `Note? note`); `Note`: trim, 1..500 code points, empty after trim = null (AC-05.11)                                                                                                                                                       |
| P-6  | `validateIncomeExpense` returns all field errors at once (AC-05.3 "each"): type missing; amount empty, malformed, tooManyDecimals, notPositive, aboveMaximum; wallet missing or archived (I-13); category missing or wrong type (I-10); date after `localToday` (I-09); note too long                                                                              |
| P-7  | Amount input normalizer in `lib/domain/money`: `٠-٩` and `۰-۹` to `0-9`, `٫` to `.`; grouping (`,`, `٬`) rejected as `malformed`; raw input cap 32 characters (KR-2); 10^12 bound moves from `Money` to entry (KR-1, AC-05.12)                                                                                                                                     |
| P-8  | Formatter in `lib/core/format`: `formatMinor(int, CurrencyCode)` integer only, Latin digits, `,` grouping, currency decimals (BR-30); `formatLocalDate(LocalDate, monthName)` with month names from ARB (24 keys), digits Latin (BR-32). No `NumberFormat`, no locale input                                                                                        |
| P-9  | Overdraft (R-11): balance = `TransactionStore.balanceOf(walletId)` (R-01 SQL over all kinds, excluding `deleted`); expense only; amount > balance → MSG-06 confirm; confirmed save does not re-check                                                                                                                                                               |
| P-10 | Write: `saveIncomeExpense` inserts the row + one outbox row; when the wallet's local `hasTransactions` is false, the same outbox row carries wallet `update {hasTransactions: true}` and the local flag is set (OI-12, ADR-0010/5); `note` key absent when null                                                                                                    |
| P-11 | Voice prefill: enum category to default id (`food`→`def-food`, `transport`→`def-transport`, `shopping`→`def-shopping`, `entertainment`→`def-entertainment`, `salary`→`def-salary`, `other`→`sys-other-expense` or `sys-other-income` by type); `double` amount shown as text through `toStringAsFixed(currency decimals)` and parsed by P-7 (C-13 debt until B-16) |
| P-12 | Legacy edit (add sheet with `existingTransaction`) and delete (details) hidden until B-11; legacy rows in Firestore no longer listed (MSE 31 Q3)                                                                                                                                                                                                                   |
| P-13 | OI-26: `CorruptStoredValueException` stays in `lib/data` (no domain type); the list provider surfaces it as `AsyncError`; `errorMessage` default branch shows MSG-16 and logs `runtimeType` only through `debugPrint` (no `toString()` text)                                                                                                                       |

### Parts (as built; contract → implementation; 702 → 738 tests)

| Part    | Layer        | Scope                                                                    | Tests   | Commits                                                         |
|---------|--------------|--------------------------------------------------------------------------|---------|-----------------------------------------------------------------|
| B09-1   | domain       | `Transaction`, `Income`, `Expense`, `Note`                               | #1–#7   | `5aeb417`, `496096d`                                            |
| B09-2   | domain       | `parseMoney` normalizer and 32 cap; `Money` unbounded (KR-1, KR-2)       | #8–#14  | `ca31247`, `0711b6a`                                            |
| B09-3   | domain       | `validateIncomeExpense` (all field errors, P-6)                          | #15–#22 | `0aa17a9`, `db57f60`                                            |
| B09-4   | domain       | `TransactionStore` port (incl. `create`), `checkOverdraft`, KR-3         | #23–#25 | `dcf2e04`, `3f86a8b`                                            |
| B09-5   | core, l10n   | `formatMinor`, `formatBigMinor` (OI-4), `formatLocalDate`, ARB months    | #26–#32 | `bd8eaaf`, `ea798c0`                                            |
| B09-6   | presentation | `formatMoney` adapter over the core formatter (B09-6 + B09-7)            | #33–#34 | `b831be4`, `85d1a8c`                                            |
| B09-8   | data         | `TransactionsWriter.saveIncomeExpense` (OI-12)                           | #35–#40 | `da92d6b`, `07eeec8`                                            |
| B09-9   | data         | `DriftTransactionStore` (ADR-0013 join, strict decode, R-01 SQL)         | #41–#48 | `1d1d3c9`, `1a72512`                                            |
| B09-10  | core         | `transactionStoreProvider`, `transactionIdProvider` (no writer provider) | #49–#50 | `d488a72`, `8a7840b`                                            |
| B09-11  | presentation | `RecordTransaction`, `transactionsListProvider`, `test/support` harness  | #51–#58 | `49d4fab`, `350861b`                                            |
| B09-12a | presentation | ARB texts, MSG-06, field error text, P-11 prefill, option providers      | #59–#64 | `a15f78c`, `d7f3fb0`                                            |
| B09-12b | presentation | Add sheet on `RecordTransaction`; legacy Edit and C-21 removed           | #65–#76 | `9d2c7dc`, `f99a519` (amendment + use-case deletion), `679d994` |
| B09-13a | presentation | Details on Drift; Delete hidden (P-12); unmapped-error log (P-13)        | #77–#83 | `94c3dd8`, `2f002fe`                                            |
| B09-13b | presentation | List on Drift: day groups, kind filter, decode error as MSG-16           | #84–#90 | `4fc2d6a`, `27a6d07`                                            |
| B09-13c | presentation | Wallet balances from `balanceOf` (R-01, all time); window note removed   | #91–#97 | `d7398b2`, `784c493` (amendment #27), `b2e67f1`                 |

15 parts (draft 13). 97 contract tests added, 61 legacy tests retired (B-01 K-01 test, add sheet 21 + 2, details 5, filters 4, wallets overview 28).

### As built changes

| ID   | Change from the draft plan                                                                                     |
|------|----------------------------------------------------------------------------------------------------------------|
| D-1  | Amount normalizer inside `parseMoney`; no `amount_input.dart` (B09-2)                                          |
| D-2  | KR-3 moved from B09-2 to B09-4                                                                                 |
| D-3  | B09-6 and B09-7 merged: `formatMoney` keeps its file and name, body over the core formatter (owner 2026-12-10) |
| D-4  | OI-4 closed in B09-5 through `formatBigMinor` (owner 2026-12-10)                                               |
| D-5  | `TransactionStore.create` added to the port (inferred from `WalletStore`; owner ran the contract unchanged)    |
| D-6  | No public writer provider: `transactionStoreProvider` builds its own `TransactionsWriter` (ADR-0001)           |
| D-7  | B09-12 split into 12a (texts, prefill, options) and 12b (sheet) (owner 2026-12-12)                             |
| D-8  | `f99a519` (contract) also holds the C-21 use-case deletion staged by impl round 1; not amended                 |
| D-9  | `openInMemory()` closes stream queries synchronously (Drift widget-test hang); C10 provider change reverted    |
| D-10 | B09-13 split into 13a, 13b, 13c (prompt-part limits, 2026-12-13)                                               |
| D-11 | 13a: category lookup only in the transaction's own type list (accepted deviation, ADR-0013)                    |
| D-12 | 13b: period totals card stays legacy (P-4, OI-36); 13c: conversion to display currency stays legacy (OI-31)    |

### Commit order
`docs(B-09): open block…` (`d92161c`) → `chore(B-09): PR-title check (OI-30)` (`44ab4da`) → `docs(B-09): plan` → B09-1 contract → B09-1 impl → … → B09-13c → manual check (ar, en) → `docs(B-09): close` → push once (G-4) → PR `feat(B-09): income and expense` (G-5, `pr-title` check).

### Risks and questions
| #   | Item                                                                                                                                                                                    |
|-----|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| R1  | Part count 13 exceeds the MSE 31 estimate (11): OI-28 call-site migration adds two refactor parts. Still one story (MSE 31 Q4); OI-28 is the separable block if review load is too high |
| R2  | Wallets overview total converts with legacy `rateBetween` (`double`, OI-31); balances become Drift-based, conversion stays legacy until B-12/B-13                                       |
| R3  | P-7 rejects `,` in input: a pasted `1,234.50` is `malformed`. Decided: reject (owner 2026-12-10)                                                                                        |
| R4  | `Intl.defaultLocale` test (OI-28) needs `intl` only in the test; `lib/core/format` imports no `intl`                                                                                    |
| R5  | Rules v2 not deployed until B-15: transactions reach Firestore only then                                                                                                                |
