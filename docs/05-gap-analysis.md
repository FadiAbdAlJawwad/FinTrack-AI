# 05-gap-analysis — FinTrack-AI

Status: Accepted v1.4 · 2026-11-15
Changes in v1.2 (legacy cleanup review): headers, MSG-15, test count, C-21 result, M-10 stage, OI-1 closed, rate wording
Changes in v1.3 (S03/S04 alignment, `claude/fintrack/08-s03-s04-alignment-review.md`): backlog Status column (single source of stage status), stage 0 item "Gate and guards", spikes moved here from progress, C-24.C-26 
Changes in v1.4 (FinTrack project review): backlog IDs B-nn, C-22 resolved, C-24 covers `bench-check.ps1`, C-27, R-04 commit order, OI-2 · Owner: Fadi Abd AlJawwad
Compares the code on `main` (= local copy, owner 2026-11-15) with `docs/01..04` and ADR-0001..0008.
Scope read: domain models, DTOs, repositories, rate service, money utilities, AI parsing, voice screen, auth sign-out, app lock, access rules, Android manifest, architecture test, test inventory (66 test files), current `AGENTS.md`. Widgets and screens were inventoried, not read line by line.

## 1. Verdict

The UI layer, theme, localization, app lock, and auth flows are reusable. The domain and data layers do not match the accepted documents: no transfers, no wallet currency, fixed categories, double-based rates and AI parsing, a Firestore-cache data layer, and rules without cross-document checks. The gap is a **rebuild of domain + data behind the existing UI**, delivered story by story (strangler approach), not a full rewrite.

Existing Firestore data is test data (owner, 2026-11-15): **no migration**; collections are deleted before the new sync starts.

---

## 2. Keep

| ID   | Item                                                              | Evidence                                                                            | Note                                             |
|------|-------------------------------------------------------------------|-------------------------------------------------------------------------------------|--------------------------------------------------|
| K-01 | Integer minor units + per-currency decimals (ILS 2, USD 2, JOD 3) | `AppCurrency.decimals`, `parseMinorUnits` (no floating point, no rounding on input) | Move into `lib/domain` as `Money`/`CurrencyCode` |
| K-02 | Bilingual UI, ARB files ar/en                                     | `lib/l10n/intl_ar.arb`, `intl_en.arb`                                               | Add MSG-01..15 keys                              |
| K-03 | App lock with device-credential fallback, 30 s timeout            | `biometricOnly: false`, `AppLockNotifier.lockTimeout`                               | See C-14 for the boundary                        |
| K-04 | Firebase Auth (email/password, Google, reset)                     | `auth_repository_impl.dart`                                                         | Adapter behind `AuthGateway`                     |
| K-05 | `allowBackup="false"`                                             | AndroidManifest                                                                     | Matches S5                                       |
| K-06 | Theme, design tokens, shared widgets, GoRouter                    | `lib/core/theme`, `lib/core/widgets`, routing                                       | Kept as `lib/core` (no business rules)           |
| K-07 | Emulator access-rule test harness                                 | `tools/rules-test`                                                                  | Reused for ADR-0003 rules                        |
| K-08 | CI running analyze + test                                         | `.github/workflows/ci.yml`                                                          | Extended (C-17, C-18)                            |
| K-09 | Speech-to-text on device, locale-aware                            | `use_speech_recognition`, voice screen                                              | Front end of US-07                               |
| K-10 | Typed error translation pattern                                   | `translateTransactionError`                                                         | Same pattern in new adapters                     |

---

## 3. Change

| ID   | Gap (code → docs)                                                                                                                                                                                     | Spec / ADR                          | Decision                                                          |
|------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-------------------------------------|-------------------------------------------------------------------|
| C-01 | Per-feature `domain/data/presentation` → shared `lib/domain` kernel + `lib/data` + feature slices; features import each other today (wallets → transactions use cases)                                | ADR-0001                            | Change                                                            |
| C-02 | Firestore cache as store, 12-month window, 1,000-doc cap → Drift source of truth + outbox + staged sync                                                                                               | ADR-0002, R-01, AC-10.6             | Change                                                            |
| C-03 | `TransactionModel` single class, `type` income/expense only → sealed `Income`/`Expense`/`Transfer` + transfer fee                                                                                     | M2, M3, US-06                       | Change                                                            |
| C-04 | Transaction carries its own currency; wallet has none (only `openingBalanceCurrency`) → wallet currency immutable, transaction currency = wallet currency                                             | BR-02, I-03, I-23                   | Change                                                            |
| C-05 | `date` as `DateTime` / ISO string with time → calendar date                                                                                                                                           | M4, I-09                            | Change                                                            |
| C-06 | Fixed `TransactionCategory` enum (also in rules) → `Category` entity, defaults + custom + system keys                                                                                                 | US-13, I-15, I-22                   | Change                                                            |
| C-07 | `title` (≤ 100 chars) → optional `note`                                                                                                                                                               | Domain glossary                     | Change (rename; keep 100-char limit unless spec says otherwise)   |
| C-08 | Wallet `icon` and `isDefault` inside the model → appearance in `PreferenceStore`; no default wallet concept                                                                                           | M7, AC-03.7                         | Change                                                            |
| C-09 | No wallet status → active/archived lifecycle, restore, delete only without transactions                                                                                                               | US-04, I-14, I-27                   | Change                                                            |
| C-10 | Opening balance optional and > 0 → required, ≥ 0, minor units in wallet currency                                                                                                                      | AC-03.1, AC-03.6, I-18              | Change                                                            |
| C-11 | Rates: `double`, latest only, `SharedPreferences`, per device → integer micros (ADR-0007), dated rows vs USD, synced per owner, `lastRefreshedOn`                                                     | ADR-0005, R-02b..R-05, I-21         | Change                                                            |
| C-12 | `convertMinorUnits` uses `double` → exact-decimal conversion (R-02b), half-up at display                                                                                                              | NFR-07, BR-15                       | Change                                                            |
| C-13 | AI parsing: `double` amount, unknown type → expense, date defaults to now, no future-date check, enum category match → draft with empty type, minor units, R-14..R-16                                 | BR-07, R-14..R-16, AC-07.4, AC-08.5 | Change                                                            |
| C-14 | Relock uses `elapsed > 30 s`; spec says 30 s or more locks                                                                                                                                            | AC-02.3                             | Change (`>=`)                                                     |
| C-15 | Sign-out keeps Firestore persistence (comment: "debt") → delete local database and owner secure-storage entries                                                                                       | AC-01.5, S4                         | Change                                                            |
| C-16 | Rules without `get()`, categories hard-coded, opening balance > 0, delete always allowed → ADR-0003 rule set                                                                                          | ADR-0003                            | Change (rewrite rules + emulator tests)                           |
| C-17 | Architecture test checks imports of `package:fin_track_ai/` and colors only → ADR-0001 boundary tests                                                                                                 | ADR-0001                            | Change                                                            |
| C-18 | No guard against editing tests during implementation → CI gate on `test/` changes after the contract commit                                                                                           | 02-spec Conventions, P2 T1          | Change                                                            |
| C-19 | AI proxy on Apps Script with shared secret in the app → Cloudflare Worker, token verified, limits, no shared secret                                                                                   | ADR-0004, S7                        | Change                                                            |
| C-20 | Default wallet seeding (Cash, Bank Account, PayPal, Other) without currency → no seeding; after sign-up the owner creates wallets                                                                     | AC-01.6                             | Change (remove seeding)                                           |
| C-21 | Insufficient balance: verified 2026-11-15, the add sheet **blocks** (`add_transaction_bottom_sheet.dart` shows a SnackBar and returns)                                                                | BR-12, R-11                         | Change in US-05: warn + confirm                                   |
| C-22 | `AGENTS.md` ~70 lines, duplicated rules, outdated layout, Apps Script references                                                                                                                      | P2 backlog                          | Resolved 2026-11-15: rewritten (P2 + S03/S04 packages)            |
| C-23 | Rate source: Frankfurter **v2** serves JOD; owner verified conversions against the market rate (2026-11-15)                                                                                           | ADR-0006                            | Resolved: keep source JOD; storage still changes per C-11         |
| C-24 | Gate = two commands, no format check, no ARB parity check, full output pasted → one command `dart run tools/check.dart`; replaces `bench-check.ps1` (checks the legacy layout), which is then deleted | NFR-10, S03 §16, S04 §10            | Change in B-05 "Gate and guards"                                  |
| C-25 | Legacy classes reachable from new code (similar names, `double` conversion) → architecture test: target folders never import legacy paths                                                             | ADR-0001, S04 §6                    | Change in B-05 "Gate and guards"                                  |
| C-26 | Number and date formatting left to locale defaults; Arabic-Indic input not accepted → one formatter + one input normalizer in `lib/core`                                                              | BR-30..BR-32                        | Change in US-05                                                   |
| C-27 | App-lock code has `catch (e) { return false; }` (swallowed error; found in B-00 G1 research) → typed failure from the `AppLock` adapter                                                               | AGENTS.md errors rule               | Change when the `AppLock` adapter is built; out of scope for B-00 |

---

## 4. Missing (not built)

| ID   | Capability                                                       | Spec                      |
|------|------------------------------------------------------------------|---------------------------|
| M-01 | Transfers, cross-currency transfers, transfer fees               | US-06                     |
| M-02 | Custom categories, category deletion with move to Other          | US-13                     |
| M-03 | Monthly budgets with versions                                    | US-12                     |
| M-04 | Receipt entry (camera, image budget, Worker)                     | US-08                     |
| M-05 | AI disclosure acknowledgment (MSG-08)                            | AC-07.1, BR-22            |
| M-06 | Needs attention list + MSG-09 banner                             | BR-24, AC-14.3            |
| M-07 | Historical-rate conversion in reports; conversion quality labels | AC-11.2, AC-10.4, AC-10.5 |
| M-08 | Period comparison and custom ranges                              | AC-11.3, AC-11.4, AC-11.7 |
| M-09 | Wallet archive/restore                                           | US-04                     |
| M-10 | Sign-up lands on wallet creation; system categories seeded       | AC-01.6, AC-01.7          |
| M-11 | Message catalog MSG-01..15 in ARB                                | §3 of spec                |

---

## 5. Remove

| ID   | Item                                                                        | Reason                                                                                                                                                                                                                                                                        |
|------|-----------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| R-01 | `FirestoreTransactionRepository` window, cap, `awaitWriteAck` timeout logic | Replaced by outbox (ADR-0002)                                                                                                                                                                                                                                                 |
| R-02 | `WalletMigrationService` seeding                                            | C-20                                                                                                                                                                                                                                                                          |
| R-03 | Legacy `TransactionDraft` (double amount, required type)                    | C-13                                                                                                                                                                                                                                                                          |
| R-04 | Tests of removed behavior (window, cap, timeout, seeding, legacy decoding)  | They test code that is deleted. Not a breach of test immutability: that rule covers AC tests of the current story. Each removal is listed in the PR of the story that deletes the code, in a `retire(<ID>)` commit before the contract commit, or after it in an owner `contract(<ID>)` commit (G-10), always before the implementation commit that removes the code. |
| R-05 | Apps Script proxy and `APP_SHARED_SECRET`                                   | C-19                                                                                                                                                                                                                                                                          |
| R-06 | Existing Firestore collections (test data)                                  | Owner decision: no migration                                                                                                                                                                                                                                                  |

---

## 6. Defer

| ID   | Item                           | Reason                                                         |
|------|--------------------------------|----------------------------------------------------------------|
| D-01 | Riverpod 2.6 → 3               | Not needed by any AC; record as a new ADR when stage 0 is done |
| D-02 | Local database encryption (S9) | Not in v1                                                      |
| D-03 | App Check (S3)                 | Not on Spark budget                                            |

---

## 7. Backlog (delivery order)

Each item = one story-sized branch, S03 loop: plan → contract → failing AC tests (approved commit) → implement → gate → independent review → small commit.
This table is the only place that tracks stage status (`docs/progress.md` holds the current story only). Status: `todo` · `doing` · `done YYYY-MM-DD`.

| ID   | Stage                | Item                                                                                                                                                                              | Covers                       | Depends on           | Status                                                        |
|------|----------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|------------------------------|----------------------|---------------------------------------------------------------|
| B-00 | 0 Foundation         | Legacy cleanup G0–G3                                                                                                                                                              | —                            | —                    | done 2026-11-17 (F-1 fixed; contract tag b-00-f1-contract)    |
| B-01 | 0                    | Domain kernel: `Money`, `CurrencyCode`, `Clock`, integer rates and exact conversion (ADR-0007)                                                                                    | C-01, C-12, K-01             | —                    | done 2026-11-19                                               |
| B-02 | 0                    | Drift schema v1 + `UnitOfWork` + outbox table                                                                                                                                     | C-02                         | kernel               | done 2026-11-28                                               |
| B-03 | 0                    | Spike N-5: Frankfurter v2 historical range request                                                                                                                                | C-11                         | —                    | done 2026-12-07 (findings OI-17)                              |
| B-04 | 0                    | Spike C-21: insufficient-balance behavior in current code                                                                                                                         | C-21                         | —                    | done 2026-11-15 (blocks; US-05 changes it)                    |
| B-05 | 0                    | Gate and guards: `tools/check.dart` (format, analyze, test summary, ARB parity, repo-map freshness, AGENTS size), architecture tests incl. no legacy imports, CI test-change gate | C-17, C-18, C-24, C-25       | —                    | done 2026-11-18 (C-24 runner, repo-map, AGENTS size deferred) |
| B-06 | 0                    | Access rules v2 + emulator tests + CI job (deploy and test-data deletion moved to B-15, owner 2026-12-06)                                                                         | C-16                         | —                    | done 2026-12-07                                               |
| B-07 | 0                    | Walking skeleton: **US-03 create wallet** end to end (UI → use case → Drift → outbox)                                                                                             | C-04, C-10, C-20             | B-01, B-02           | done 2026-12-05                                               |
| B-20 | 0                    | Kernel hardening (rates): `PerUsdMicros.validate` + `RateBoundError`; rate-text characterization tests, 32-character cap, `03-domain` I-28; re-review of the B-01 kernel          | OI-5, OI-6, OI-9             | kernel               | done 2026-12-06                                               |
| B-08 | 1 Core money         | US-13 categories (defaults, custom, delete) + M-10 sign-up seeding (system categories, user document)                                                                             | C-06, M-02, M-10             | B-07                 | doing                                                         |
| B-09 | 1                    | US-05 income/expense                                                                                                                                                              | C-03, C-05, C-07, C-21, C-26 | US-13                | todo                                                          |
| B-10 | 1                    | US-06 transfers + fees                                                                                                                                                            | M-01                         | US-05                | todo                                                          |
| B-11 | 1                    | US-09 edit/delete                                                                                                                                                                 | —                            | US-05, US-06         | todo                                                          |
| B-12 | 1                    | Rates (ADR-0005 + ADR-0006)                                                                                                                                                       | C-11, M-07                   | kernel, B-03, B-20   | todo                                                          |
| B-13 | 1                    | US-10 balances, net worth, display currency                                                                                                                                       | —                            | rates                | todo                                                          |
| B-14 | 1                    | US-04 archive/restore/delete; US-03 appearance (AC-03.7)                                                                                                                          | C-08, C-09, M-09             | US-03                | todo                                                          |
| B-15 | 2 Sync stage 1       | Deploy rules v2 + delete test data (first step); push + full restore; Needs attention; sign-out wipe                                                                              | C-02, C-15, M-06, R-06       | stage 1, B-06        | todo                                                          |
| B-16 | 3 Assisted entry     | Worker + `AiExtractor`; disclosure; US-07 voice; US-08 receipt                                                                                                                    | C-13, C-19, M-04, M-05, R-05 | stage 2              | todo                                                          |
| B-17 | 4 Insights & budgets | US-11, US-12                                                                                                                                                                      | M-03, M-07, M-08             | stage 1              | todo                                                          |
| B-18 | 5 Sync stage 2       | Delta pull, cursor, conflict ACs                                                                                                                                                  | ADR-0002, AC-13.6 test       | stage 2              | todo                                                          |
| B-19 | 6 Release            | NFR runs, network measurement, O-3 terms check, app lock C-14, MSG catalog                                                                                                        | C-14, M-11                   | all                  | todo                                                          |

---

## 8. Owner decisions

| ID   | Question                                                                      | Recommendation                                                               |
|------|-------------------------------------------------------------------------------|------------------------------------------------------------------------------|
| GQ-1 | Strangler approach (new domain + data behind the existing UI, story by story) | Approved 2026-11-15                                                          |
| GQ-2 | Backlog order (walking skeleton = US-03)                                      | Approved 2026-11-15                                                          |
| GQ-3 | Spikes before stage 1                                                         | Approved; C-23 resolved by owner test; C-21 resolved by code reading (block) |

## 9. Open items

| ID    | Item                                                                                                                                                                                                                                                                                                               |
|-------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| OI-20 | R-14 draft matching (B-16): default categories store a key as `name` (MSE 29 Q1); AI names match their ar and en ARB text, not the stored key. Resolve in B-16.                                                                                                                                                    |
| OI-19 | Legacy UI shows display currency USD (`currency_remote_datasource.dart`, absent `baseCurrency` → USD); v2 default is ILS (AC-01.6, domain only in B-08). Resolve in B-13.                                                                                                                                          |
| OI-18 | User doc `users/{uid}` kept: legacy `setBaseCurrency` merges into it and needs it under `validUser` (MSE 29 W3). Create-if-absent at sign-up and session start (W4). Remove both in B-13.                                                                                                                          |
| OI-17 | ADR-0012 pending N5-4/R21 (MSE 28 Q6): B-03 findings N5-1..N5-7 and MSE 28 rounds 1–6 (BOI, published dates only, stateless window). If not Accepted before B-12, it rides with B-12.                                                                                                                              |
| OI-16 | Closed 2026-12-07 (B-08): superseded by ADR-0013 (MSE 29 Q5): a deleted or missing category reads as "Other"; no reconciliation writes. AC-13.6 two-device test in B-18.                                                                                                                                           |
| OI-15 | Wallet create rule requires `hasTransactions == false` (MSE 26 Q3, B-06 P-13): the push never coalesces outbox rows of one wallet. Resolve in B-15.                                                                                                                                                                |
| OI-14 | Length caps (MSE 26 Q1): rules cap category name ≤ 50 and note ≤ 500 (rule cap ≥ domain cap). Domain caps + `[PROPOSED]` ACs equal to the rule: category name in B-08, note in B-09; both before B-15.                                                                                                             |
| OI-13 | Decided 2026-12-07 (MSE 29 Q4, W3–W5): stop writing `baseCurrency`; no `preferences/main` at creation (absent = ILS); user doc kept (OI-18); `validUser` unchanged until B-15. Close at B-08 merge.                                                                                                                |
| OI-12 | G2 (MSE 26 D2): `transactions_writer` writes no wallet `update {hasTransactions: true}`; rules v2 reject a first transaction without it (G1). Add the write and the test "first transaction row contains wallet `update {hasTransactions: true}`". Resolve in B-09 (income/expense) and B-10 (transfer).           |
| OI-11 | I-21 storage enforcement (MSE 19 Q9, MSE 21 Q11): schema v2 adds `CHECK (per_usd_micros > 0 AND per_usd_micros <= 1000000000000)` by table rebuild; the migration first deletes out-of-range rows and logs the count once; migration test with one valid row and rows `0` and `10^12 + 1`. Read side for rates = mapper skip (OI-5), not `CorruptStoredValueException`. Resolve in B-20 or B-12, whichever touches rates first. |
| OI-10 | Frankfurter client `rateText(num)` (`lib/data`, private to the adapter) + contract test with R-a, R-b (MSE-5). Resolve in the story that adds the Frankfurter client (B-12 if it adds `RateProvider`).                                                                                                             |
| OI-9  | Closed 2026-12-06 (B-20): characterization tests I-28 #1–#20, 32-character cap (#26), `03-domain` rule I-28.                                                                                                                                                                                                       |
| OI-8  | AC-06.3: storing an owner-edited converted amount as `Money` needs a checked conversion (ADR-0009). Resolve in US-06.                                                                                                                                                                                              |
| OI-7  | F-09/F-10: Arabic-Indic digits in amount input (AC-05.8), `lib/core`. Resolve in US-05.                                                                                                                                                                                                                            |
| OI-6  | Closed 2026-12-06 (B-20): B-01 kernel re-reviewed; findings KR-1..KR-4 go to MSE, carried in `progress.md` Open questions (F-07, F-08 descriptions stay lost).                                                                                                                                                     |
| OI-5  | Stored out-of-range rate must not crash data mapping: `PerUsdMicros.validate` (B-20); mapper skips the row, missing-rate path, logs `RateBoundError` (AC approved 2026-11-22); no `TypeConverter` to `PerUsdMicros`. Resolve in B-12.                                                                              |
| OI-4  | `lib/core` money formatter accepts `BigInt` (`ExactAmount.roundToMinor()` returns `BigInt`, ADR-0009). Resolve in the story that builds the formatter (eval-2 depends on it).                                                                                                                                      |
| OI-3  | Firestore rule for rates: `perUsdMicros is int`, `> 0`, `<= 1000000000000` (ADR-0009, I-21). Resolve in B-12 with the create-only rules of ADR-0011 (B-06 keeps rates `deny`).                                                                                                                                     |
| OI-2  | ADR-0001..0005 carry the date 2026-11-16 (typo; accepted 2026-11-15). Left as is: accepted ADRs are never edited (owner decision D-7, 2026-11-15)                                                                                                                                                                  |
| OI-1  | Closed 2026-11-15: commit `2f12ab7` (2026-11-14) added wallet type, opening balance, and balance check in 38 files after the code freeze (plan rule R7 in `claude/fintrack/02-option-c-plan.md`: only critical fixes). Owner decision: accepted breach, no revert; all of it is replaced by C-08, C-09, C-10, C-21 |
