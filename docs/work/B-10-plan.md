# Implementation Plan — B-10 Transfers and fees (US-06)

Backlog: 05 §7 B-10 · Covers: M-01 · ACs: AC-06.1, AC-06.2, AC-06.4..AC-06.8; AC-05.13 and AC-05.2 (OI-37) · Carried: OI-12 (transfer part), OI-31 S5 · Scope source: MSE 33 · Owner approved: P-1..P-5, P-6..P-14 2026-12-14 · Status: built (B10-1…B10-9), closed 2026-12-26

## Research

### Sources
| Item        | Where                                                                                                                         |
|-------------|-------------------------------------------------------------------------------------------------------------------------------|
| Behavior    | 02 v1.10 US-06 (AC-06.1, 06.2, 06.4..06.8), AC-05.2, AC-05.13; BR-06, BR-09..BR-12; MSG-06                                    |
| Invariants  | 03 M2, M3, I-01, I-04..I-09, I-13, I-14, I-15, I-20; R-01, R-11, R-13                                                         |
| Persistence | ADR-0002, ADR-0007, ADR-0010/3–5; 04 "fee document id is derived from its transfer id"                                        |
| Rules (v2)  | transfer schema, both wallets `hasTransactions == true` via `getAfter`; emulator test exists (`rules.test.mjs:415` P-4 batch) |
| Open items  | 05 §9 OI-12, OI-31 (S5), OI-37                                                                                                |

### Code facts (`4a6beed`) [D]
| # | Fact                                                                                                                                                                                                                  | Effect                                                                    |
|---|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------|
| 1 | `Transaction` sealed has `Income`, `Expense` only; `Expense` has no `transferId`                                                                                                                                      | B10-1                                                                     |
| 2 | 6 exhaustive switches over `Transaction`: `overdraft.dart` (2), `drift_transaction_store.dart:167`, `transaction_texts.dart:11`, `transaction_details.dart:48,59`, `transactions_screen.dart:219`                     | Adding `Transfer` breaks compile: contract commit adds stub branches (R1) |
| 3 | `saveTransfer` (B-02): no wallet lookup, no `hasTransactions` (OI-12), no S5 kind check, fee id free, fee category any non-null, fee date not checked (I-06 partial); `UnsupportedError` on fee removal (R-fee, B-11) | B10-4                                                                     |
| 4 | `synced_writers_test.dart` ADR-0010/3 and /4 call `saveTransfer` with no wallet rows, fee id `f1`, category `cat-fees`                                                                                                | Break under B10-4: KR-1                                                   |
| 5 | `DriftTransactionStore.watchAll` excludes `kind = 'transfer'`; decode rejects it; `balanceOf` SQL already sums transfers (B-09 P-3)                                                                                   | B10-5                                                                     |
| 6 | Rules: transfer create needs both wallets active, same currency as sent/received, `hasTransactions == true`; same currency ⇒ received = sent; fee = expense with `transferId` string (no Fees or date check in rules) | Domain + writer enforce I-06                                              |
| 7 | Add sheet: `TransactionTypeToggle` over domain `IncomeExpenseType` (2 values), `selectedType` starts null (AC-05.2 old text)                                                                                          | B10-8 (OI-37)                                                             |
| 8 | No rate source in v2 (MSE 33 Q1)                                                                                                                                                                                      | Received amount required cross-currency                                   |
| 9 | Fees system category id `sys-fees` (`default_categories.dart:15`)                                                                                                                                                     | Fee category                                                              |

## Plan

### Decisions
| ID   | Decision                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
|------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| P-1  | story = B-10; branch `feat/b-10-transfers` (owner 2026-12-14)                                                                                                                                                                                                                                                                                                                                                                                                             |
| P-2  | create only: AC-06.1, 06.2, 06.4..06.8; AC-06.9..06.11 in B-11 (owner 2026-12-14)                                                                                                                                                                                                                                                                                                                                                                                         |
| P-3  | B-10: S5, full I-06 in the writer, OI-12 transfer part; B-11: S2, R-fee (owner 2026-12-14)                                                                                                                                                                                                                                                                                                                                                                                |
| P-4  | Transfer = third type in the add sheet (owner 2026-12-14)                                                                                                                                                                                                                                                                                                                                                                                                                 |
| P-5  | `Transfer` joins the sealed family; `Expense` gets optional `transferId`; fee only through its transfer (owner 2026-12-14)                                                                                                                                                                                                                                                                                                                                                |
| P-6  | `Transfer(id, fromWalletId, toWalletId, Money sent, Money received, Money? fee, LocalDate date, Note? note)`. Constructor guards: sent, received > 0 (I-01); from ≠ to (I-04); same currency ⇒ received == sent (I-05); fee > 0 and fee currency = sent currency when present. Fee wallet, category, date are not fields: derived (I-06 by construction). `watchAll` returns the fee row as `Expense(transferId: …)` too, so lists and totals treat it as an expense (M3) |
| P-7  | Fee id = `'<transferId>-fee'` (04: derived from the transfer id; I-07)                                                                                                                                                                                                                                                                                                                                                                                                    |
| P-8  | `validateTransfer` returns all field errors at once (as P-6 of B-09). Source wallet uses `TransactionField.wallet`; new fields `toWallet`, `amountReceived`, `fee`; new error `sameAsSource` (AC-06.6). Received: same currency → not read, = sent; cross-currency → `empty` when blank (AC-06.7), parsed in destination decimals. Fee: blank or 0 → no fee; parsed in source decimals; negative `notPositive`; `aboveMaximum` as AC-05.12                                |
| P-9  | Overdraft (R-11, AC-06.8): `checkOverdraft(Transfer, sourceBalance)`: sent + fee > balance → needsConfirmation; equal → clear                                                                                                                                                                                                                                                                                                                                             |
| P-10 | AC-06.5 simulated failure: test-only SQLite trigger `BEFORE INSERT ON transactions WHEN NEW.transfer_id IS NOT NULL → RAISE(ABORT)`; assert no transfer row, no fee row, no outbox row, both wallet flags unchanged                                                                                                                                                                                                                                                       |
| P-11 | KR-1: `synced_writers_test.dart` ADR-0010/3 and /4: add wallet rows `w1`, `w2`; fee id `t1-fee`; category `sys-fees`. Expected key set changes to `transactions/t1-fee`, `categories/sys-fees` (intent unchanged). Owner approved 2026-12-14 (prior-story test expectation)                                                                                                                                                                                               |
| P-12 | Voice/receipt draft: Transfer option not offered (I-20: a draft becomes income or expense only); draft opens with no type (AC-05.2); manual entry opens with Expense (AC-05.13, OI-37)                                                                                                                                                                                                                                                                                    |
| P-13 | List and details show a transfer read-only (from → to, sent, received when cross-currency, fee); a fee row is an expense row in category Fees; edit and delete stay hidden (B-09 P-12, AC-06.11 in B-11)                                                                                                                                                                                                                                                                  |
| P-14 | Type filter: Income and Expense filters exclude transfers; transfers appear under "all" only; no Transfer chip (BR-09)                                                                                                                                                                                                                                                                                                                                                    |

### Parts (as built; contract → implementation; 738 → 792 tests)

| Part   | Layer        | Scope                                                                 | Tests   | Commits              |
|--------|--------------|-----------------------------------------------------------------------|---------|----------------------|
| B10-1  | domain       | `Transfer` (P-6), `Expense.transferId`; stub branches in the switches | #1–#7   | `98f04bc`, `af9deef` |
| B10-2  | domain       | `validateTransfer` (P-8; AC-06.6, AC-06.7, BR-06)                     | #8–#16  | `bbbb9a7`, `e25cb2c` |
| B10-3  | domain       | `checkOverdraft` for `Transfer` (P-9; AC-06.8)                        | #17–#19 | `094040c`, `7e3c348` |
| B10-4  | data         | `saveTransfer`: S5, I-05, I-06, fee id (P-7), OI-12, AC-06.5 (P-10)   | #20–#26 | `826599b`, `4609acf` |
| B10-5  | data         | `DriftTransactionStore`: create and read transfers and fee rows       | #27–#32 | `ef41983`, `6fe99a7` |
| B10-6  | presentation | `RecordTransfer` (AC-06.1, AC-06.2, AC-06.4, AC-06.6, AC-06.8)        | #33–#37 | `013cb10`, `4cd406a` |
| B10-7  | presentation | 7 ARB keys (en, ar), field error text                                 | #38–#39 | `d2bfc15`, `2d142f4` |
| B10-8a | presentation | Add sheet: 3-way type control, OI-37 defaults, transfer layout        | #40–#43 | `5372dda`, `cc94f7a` |
| B10-8b | presentation | Add sheet: save through `RecordTransfer`, MSG-06                      | #44–#49 | `64ef153`, `f68e09e` |
| B10-9  | presentation | List row and details (P-13), type filter guard (P-14), 5 ARB keys     | #50–#54 | `95173ba`, `ae33084` |

10 parts (draft 9), 54 contract tests added, no test retired.

### As built changes

| ID   | Change from the approved plan                                                                                                                        |
|------|------------------------------------------------------------------------------------------------------------------------------------------------------|
| D-1  | KR-1 extended from 2 to 5 B-02 tests: I-08 and ADR-0010/2, /3, /4 in `synced_writers_test.dart`, 0010/9 in the storage types test (owner 2026-12-14) |
| D-2  | KR-2: one `Transfer()` case in the B-09 `M2 #7` switch helper, compile only (owner 2026-12-14). R1 had listed `lib` switches only                    |
| D-3  | KR-3: B-09 #41 now expects the transfer row in `watchAll` (owner 2026-12-15)                                                                         |
| D-4  | KR-4: B-09 sheet tests #66, #72, #73 follow OI-37 (owner 2026-12-19)                                                                                 |
| D-5  | A type change keeps the category only when it matches the new type; supersedes B-09 12a K2 (owner 2026-12-19)                                        |
| D-6  | A draft never applies its suggested type (BR-07, AC-05.2); corrects B-09 12b C2                                                                      |
| D-7  | B10-8 split into 8a (type control, layout) and 8b (save). The first 8a commit held contract and implementation; split locally before push            |
| D-8  | `create(Expense with transferId)` throws `ArgumentError`: a fee is created only through its transfer (P-5)                                           |
| D-9  | The list row shows the sent amount only; received and fee are in details (narrower than P-13; B10-9 contract C1, C3)                                 |
| D-10 | Details: received and fee are left-to-right in Arabic; `_DetailRow` value wraps (fixes a B-09 overflow with long notes)                              |
| D-11 | `_parseAmount` in `transfer_validation.dart` repeats the amount rules of `validateIncomeExpense`; accepted debt (OI-41)                              |
| D-12 | Default executor changed to Claude Code Sonnet from B10-7 (MSE 38; `42fc778`, `de20796`, `9213a01` ride in this branch)                              |

### Commit order
`docs(B-10): open block…` (`4a6beed`) → `docs(B-10): plan` → B10-1 contract → B10-1 impl → … → B10-9 → manual check (ar, en) → `docs(B-10): close` → push once (G-4) → PR `feat(B-10): transfers and fees` (G-5, `pr-title` required).

### Risks and questions
| #  | Item                                                                                                                                                                                               |
|----|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| R1 | Adding `Transfer` breaks 6 exhaustive switches: B10-1 contract commit carries `Transfer` branches that throw `UnimplementedError('B10-x')` (B-09 B09-1 pattern); each later part replaces its stub |
| R2 | Dashboard, analytics, period totals stay on legacy Firestore (OI-36): transfers do not show there until B-13/B-17                                                                                  |
| R3 | Wallets overview conversion stays legacy `rateBetween` (OI-31); balances are Drift (R-01 already covers transfers)                                                                                 |
| R4 | Rules unchanged: no `tools/rules-test` run needed unless `firestore.rules` changes                                                                                                                 |
| R5 | `saveTransfer` keeps `UnsupportedError` on fee removal until B-11 (create never removes a fee)                                                                                                     |
