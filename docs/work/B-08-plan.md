# Implementation Plan — B-08 Categories (US-13) + sign-up seeding (M-10)

Backlog: 05 §7 B-08 · Covers: C-06, M-02, M-10 · ACs: AC-13.1..AC-13.5, AC-13.7, AC-13.6 (single-device part), AC-01.6, AC-01.7 · Scope source: ADR-0013, MSE 29 (rounds 1–3) · Owner approved: P-1..P-5 2026-12-07; P-6..P-12 pending

## Research

### Sources
| Item        | Where                                                                                           |
|-------------|-------------------------------------------------------------------------------------------------|
| Behavior    | 02 v1.7 US-13 (AC-13.1..AC-13.7); AC-01.6, AC-01.7                                              |
| Invariants  | 03 I-10, I-12, I-15, I-22 (ADR-0013), I-23, I-26; Category lifecycle                            |
| Persistence | ADR-0002, ADR-0010/3–6; B-02-plan op table (categories: `set` / `update` / `update {deleted}`)  |
| Read rule   | ADR-0013 (effective category, LEFT JOIN, kind guard)                                            |
| Rules (v2)  | `validCategory` (name `(?s)^.{1,50}$`, systemKey closed set); no category check on transactions |
| Open items  | 05 §9 OI-13, OI-14, OI-18, OI-19, OI-20                                                         |

### Code facts (`b8049fb`) [D]
| # | Fact                                                                                                          | Effect                                        |
|---|---------------------------------------------------------------------------------------------------------------|-----------------------------------------------|
| 1 | Drift `categories` table exists; no entity, port, store or writer                                             | C1, C2 add them; no schema change             |
| 2 | `transactions.categoryId` nullable (transfers); `budgets` table exists, no writer                             | C3 tests seed rows directly                   |
| 3 | Legacy `TransactionCategory` enum feeds the legacy add-transaction UI                                         | Replaced in B-09, untouched here              |
| 4 | Legacy `auth_repository_impl.dart` writes `users/{uid}` with `set`; Google path adds `baseCurrency: 'USD'`    | C4 (Q4, W3, W4)                               |
| 5 | Legacy `currency_remote_datasource.dart` reads `baseCurrency` (absent → USD), writes it with `merge: true`    | User doc kept (OI-18); USD divergence (OI-19) |
| 6 | `walletIdProvider` (`lib/core/providers/database_providers.dart`) = id pattern; `databaseProvider` is per uid | Same pattern for category ids and the hook    |
| 7 | Router sends a signed-in user on an auth screen to `homeScreen` (`router_generator.dart`)                     | AC-01.6 landing (P-10)                        |
| 8 | Features never import `lib/data` or another feature; wiring is `lib/core`                                     | Hook and user-doc writer wired in `lib/core`  |

## Plan

### Decisions
| ID   | Decision                                                                                                                                                                                      | Source                   |
|------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|--------------------------|
| P-1  | Branch `feat/b-08-categories` (renamed local B-03 branch; carries `178f876`)                                                                                                                  | Owner                    |
| P-2  | Docs commit `b8049fb`: B-03 closed, B-08 open, MSE 21 Q10 Depends, MSE 29 texts, ADR-0013                                                                                                     | Owner, MSE 28 Q6         |
| P-3  | Fixed ids: `sys-fees`, `sys-other-expense`, `sys-other-income`, `def-food`, `def-transport`, `def-shopping`, `def-entertainment`, `def-salary`; stored `name` = key (P-9)                     | Owner, MSE 29 Q1         |
| P-4  | `CategoryName`: trim, 1..50 code points (AC-13.7); uniqueness case-insensitive per type over non-deleted rows + defaults' ar and en text                                                      | Owner, MSE 29 Q1         |
| P-5  | AC-13.2 here = domain (I-10) + store `watchActive(type)`; record-income UI in B-09                                                                                                            | Owner                    |
| P-6  | Delete custom = category tombstone + its non-deleted budget tombstones, one outbox row, no transaction write; default → typed failure                                                         | ADR-0013                 |
| P-7  | Effective category = one SQL fragment constant in `lib/data/drift/` used through `customSelect`; no view, no schema change                                                                    | ADR-0013 (proposed)      |
| P-8  | User-doc writer moves to `lib/data/auth/user_document_writer.dart` (create-if-absent `runTransaction`, no `baseCurrency`); legacy auth repo calls it through a `lib/core` provider            | MSE 29 W4, A4 (proposed) |
| P-9  | Stored keys: `fees`, `otherExpense`, `otherIncome`, `food`, `transport`, `shopping`, `entertainment`, `salary`; ARB keys `categoryDefault<Key>`                                               | MSE 29 Q1, Q2 (proposed) |
| P-10 | AC-01.6/AC-01.7 landing: a signed-in user with no active wallet who leaves an auth screen lands on `walletsScreen` with the create sheet open; otherwise `homeScreen`                         | MSE 29 Q8 (proposed)     |
| P-11 | Reserved names: the feature passes the defaults' ar and en ARB text per type to the domain validator as data (no Flutter in `lib/domain`)                                                     | MSE 29 Q1 (proposed)     |
| P-12 | Hook: `ensureDefaultCategoriesProvider` in `lib/core/providers`, after `databaseProvider`, one `UnitOfWork.run`, outbox row only for inserted rows; user-doc ensure best-effort, typed result | MSE 29 Q3, W4 (proposed) |

### Parts (contract → impl per part; tests named by AC/I ID)
| Part | Scope                                                                                                                                                                    | Tests                                                                                                                                                                                                                 | n  |
|------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----|
| C1   | `lib/domain/categories/`: `Category`, `CategoryType`, `SystemKey`, `CategoryName`, `defaultCategories`, `validateNewCategory`, `CategoryStore` port; `displayCurrencyOf` | AC-13.1 list (8 rows, types); I-15 one per system key, systemKey ⇒ isDefault; AC-13.3 case/trim, vs reserved ar/en; AC-13.7 empty, 50 ok, 51, emoji code points; I-10; AC-01.6 ILS default                            | 12 |
| C2   | `lib/data/drift/drift_category_store.dart` + `categories_writer.dart`: `ensureDefaults`, `create`, `watchActive(type)`, `activeNames(type)`                              | AC-13.1 seed writes 8 rows + 1 outbox row; second run writes nothing; partial (3 present) → outbox has 5 only; AC-13.2 by type; AC-13.3 deleted name reusable; outside UoW → `StateError`                             | 7  |
| C3   | `deleteCustom` + effective-category fragment                                                                                                                             | AC-13.4 one row (category + budgets), no tx write; AC-13.5 default → failure, nothing written; ADR-0013: deleted → Other by kind (2), missing → Other then real, transfer NULL kept, Fees kept; AC-13.6 single-device | 9  |
| C4   | Hook (P-12), user-doc writer (P-8), router (P-10)                                                                                                                        | Hook seeds on open; hook failure does not block; writer: absent → create without `baseCurrency`, present → no write; AC-01.6/AC-01.7 landing; existing user → home                                                    | 6  |
| C5   | `lib/features/categories/`: list by type (defaults from ARB), add sheet, delete for custom with confirm; settings entry; ARB ar/en                                       | AC-13.3 field error; AC-13.7 field error; AC-13.5 no delete for default; AC-13.4 confirm then gone; ar + en screenshots                                                                                               | 5  |

### Commit order
`docs(B-08): plan` → C1 contract → C1 impl → C2 … C5 (contract commits hold tests only, G-10) → `docs(B-08): close` (progress, lessons) → PR (title `feat(B-08): categories and sign-up seeding`, G-5).

### Risks and questions
| #  | Item                                                                                                                                                      |
|----|-----------------------------------------------------------------------------------------------------------------------------------------------------------|
| R1 | I-12 is local only: two devices can create "Coffee" offline with different ids → duplicate names after sync. MSE question Q9 (accept, or B-18 merge rule) |
| R2 | C4 user-doc writer needs a Firestore fake for tests; no fake package in `pubspec.yaml` (dependency needs owner approval) or a port + hand-written fake    |
| R3 | Every later transaction read path must use the P-7 fragment (ADR-0013 Negative); B-09+ prompts must name it                                               |
| R4 | Rules v2 not deployed until B-15: categories reach Firestore only then                                                                                    |
