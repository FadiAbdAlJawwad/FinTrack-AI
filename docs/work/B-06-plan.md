# Implementation Plan — B-06 Access rules v2 + emulator tests

Backlog: 05 §7 B-06 · Covers: C-16 (R-06 moves to B-15, owner D5) · Scope source: ADR-0003, ADR-0008, ADR-0010/2, ADR-0011 (Accepted 2026-12-06), MSE doc 26 · Owner approved: 2026-12-06 (D5; Q1–Q4 answered by MSE 26)

## Research

### Sources
| Item                       | Where                                                                                     |
|----------------------------|-------------------------------------------------------------------------------------------|
| Rule set                   | ADR-0003 Decision; ADR-0008 Decision (archived check on create and move only)             |
| Rates                      | ADR-0011 Decision (rates `deny` in B-06; create-only rules in B-12)                       |
| Server timestamp           | ADR-0010/2 (push adds `serverUpdatedAt` to every write)                                   |
| Invariants                 | `03-domain` I-01, I-02, I-03, I-04, I-05, I-13, I-14, I-17, I-18, I-19, I-23, I-24              |
| ACs                        | AC-04.1, AC-04.3, AC-04.8 (both orders), AC-04.9, AC-09.8, AC-13.4, AC-13.6; NFR-08, BR-27 |
| Wire shapes                | `lib/data/drift/wallets_writer.dart`, `transactions_writer.dart`; `tables.dart` for the rest |

### Code facts (`main` `df299d4`) [D]
| # | Fact                                                                                                   | Effect                                                     |
|---|--------------------------------------------------------------------------------------------------------|------------------------------------------------------------|
| 1 | `firestore.rules` = v1 (legacy shapes, no `get()`); legacy datasources still write v1                  | v2 replaces the file; not deployed until B-15 (D5)         |
| 2 | Wire shapes exist only for wallets and transactions; categories, budgets, preferences = Drift columns  | Rules for those three follow `tables.dart` names (risk R2) |
| 3 | `transactions_writer` writes no `update {hasTransactions: true}` (G2)                                  | OI row → B-09, B-10                                        |
| 4 | CI C-18 gate checks `test/`, `integration_test/` only; no rules job                                    | P-6, P-7                                                   |
| 5 | `rules.test.mjs` (485 lines) tests v1 shapes                                                           | v1 tests retired before the first contract commit (P-5)    |
| 6 | Only `Wallet.maxCodePoints = 50` exists (`lib/domain/wallets/wallet.dart`); no cap for category name, note | P-11; OI rows for B-08, B-09                               |

## Plan

### Decisions
| #    | Decision                                                                                                                              | Source             |
|------|---------------------------------------------------------------------------------------------------------------------------------------|--------------------|
| P-1  | Scope: rules + emulator tests + CI job. Deploy and R-06 test-data deletion are the first step of B-15                                 | Owner D5           |
| P-2  | Rates: `allow read: if isOwner; allow write: if false` + 1 deny test                                                                   | MSE 26 D1, ADR-0011 |
| P-3  | Wallet delete = `update {deleted: true}` only while stored `hasTransactions == false`, affected keys ⊆ {deleted, serverUpdatedAt}; hard delete denied everywhere | MSE 26 D2 |
| P-4  | Every transaction create requires `getAfter(wallet).data.hasTransactions == true` (transfer: both wallets; fee: its wallet) (G1)       | MSE 26 D2          |
| P-5  | v1 tests deleted in `retire(B-06)` before the first contract commit; `validUser` unchanged, with regression tests                      | agent-routing; MSE 26 D4 |
| P-6  | C-18 path: `-- test/ integration_test/ 'tools/rules-test/*.test.mjs'`; `ci.yml` change committed before the first contract commit; G-10 text names the third path and the remaining gap (later `ci.yml` edits) | Owner 2026-12-06 |
| P-7  | CI job `rules-test`: Node + Java + `npm ci && npm test` in `tools/rules-test`; no new dependency                                       | ADR-0003 Verification |
| P-8  | All rule tests stay in `rules.test.mjs` (gate glob covers it; a separate harness file would sit outside the gate)                     | P-6                |
| P-9  | Every deny test starts from the valid document of an allow test in the same part, so a deny passes only for its own reason            | [I]                |
| P-11 | Caps: wallet name ≤ 50, category name ≤ 50, note ≤ 500. Rule cap ≥ domain cap, always. Emulator test: a 50-code-point name with emoji (does `size()` count code points?) | MSE 26 Q1 |
| P-12 | I-05 in rules: `sentCurrency` = source wallet currency, `receivedCurrency` = destination wallet currency, same currency ⇒ `amountReceivedMinor == amountSentMinor`; 0 extra reads | MSE 26 Q2 |
| P-13 | Wallet create requires `hasTransactions == false`. Constraint for B-15: never coalesce outbox rows of one wallet                       | MSE 26 Q3          |
| P-14 | No category check on transaction writes; AC-13.6 is a client-side pull reconciliation                                                 | MSE 26 Q4          |
| P-10 | Docs from MSE 26: ADR-0011 verbatim + ADR-0005 "Amended by" + 04 §6 rates line; 03 I-03 and I-05 → `Domain + Rules (ADR-0003)`, DQ-1 closed; B-02-plan op table rows (wallets delete marker, rates per (date, currency)); 05 §9 OI rows: G2 (B-09, B-10), D4 (B-08), caps (B-08 category name, B-09 note), P-13 (B-15), AC-13.6 in US-14/B-08 plan; OI-3 → ADR-0011 | MSE 26, owner |

### Commit order
| # | Commit                                                                                     | Who   |
|---|--------------------------------------------------------------------------------------------|-------|
| 1 | `docs(B-06): open block` (handoff 43 items 1–3, P-10 docs, D5 in 05 §7, this plan)         | agent |
| 2 | `chore(B-06): rules-test CI job and C-18 path` (P-6, P-7) + G-10 text                      | agent |
| 3 | `retire(B-06): v1 rule tests`                                                              | owner |
| 4 | contract parts R1–R8                                                                       | owner |
| 5 | `feat(B-06): R9 access rules v2`                                                           | agent |
| 6 | `docs(B-06): R10 close`                                                                    | agent |

### Parts (all in `tools/rules-test/rules.test.mjs`)
| Part | Tests                                                                                                                                                                         | n |
|------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---|
| R1   | Harness (v2 builders, batch helper, `serverTimestamp`) + wallet create: valid; I-24 kind; I-24 currency; I-18 −1 denied; I-18 0 allowed; extra field; P-13 flag true denied; `serverUpdatedAt ≠ request.time` | 8 |
| R2   | Wallet update: I-23 currency change; flag true → false; AC-04.1 delete marker allowed; I-14 marker with flag true; marker with extra keys; hard delete; write to deleted wallet; other uid read (NFR-08) | 8 |
| R3   | Income/expense create: valid in batch with wallet flag; G1 without flag; wallet already flagged; I-01 zero; I-02 double; I-03 currency mismatch; missing wallet; deleted wallet | 8 |
| R4   | I-13/ADR-0008: create in archived denied; move into archived denied; amount edit, delete marker, AC-13.4 category change in archived allowed; AC-09.8 edit after delete; hard delete | 7 |
| R5   | Transfer + fee: valid batch (≤ 20 `get`, verified); I-04; amountSent 0; into archived wallet; fee without wallet flag; I-05 sent currency ≠ source wallet; I-05 same currency, amounts differ | 7 |
| R6   | AC-04.8 deletion first; AC-04.8 transaction first; P-11 wallet name 51 denied; 50 code points with emoji allowed; note 501 denied; category name 51 denied | 6 |
| R7   | Categories: valid create; I-23 type change; deletion marker. Budgets: valid; I-17 zero limit. Preferences: valid; extra field                                                  | 7 |
| R8   | Rates write denied (P-2); `validUser` create, `createdAt` change denied, other uid; default deny on unknown path                                                                | 5 |
| R9   | `firestore.rules` v2 (implementation; tests read-only)                                                                                                                         | — |
| R10  | `progress.md`, 05 §7 status, lessons                                                                                                                                           | — |

About 56 tests. Gate per part: emulator suite runs; new tests fail only because v2 rules are missing (contract) or pass (R8). Flutter gate unchanged (no Dart change) but run at R9 and R10.

### Risks
| #  | Risk                                                                                                         |
|----|--------------------------------------------------------------------------------------------------------------|
| R1 | Rules ahead of writers for categories, budgets, preferences: B-08, B-17 writers may need rule changes (new contract) |
| R2 | Deny tests that pass under v1 rules prove nothing until R8; P-9 mitigates                                    |
| R3 | `ci.yml` edits after the contract stay undetected (recorded in G-10)                                         |
