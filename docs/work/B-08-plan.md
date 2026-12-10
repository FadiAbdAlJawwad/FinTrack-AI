# Implementation Plan — B-08 Categories (US-13) + sign-up seeding (M-10)

Backlog: 05 §7 B-08 · Covers: C-06, M-02, M-10 · ACs: AC-13.1..AC-13.5, AC-13.7, AC-13.6 (single-device part), AC-01.6, AC-01.7 · Scope source: ADR-0013, MSE 29 (rounds 1–3) · Owner approved: P-1..P-12 2026-12-07 (P-7 form 2026-12-08); D3–D14 2026-12-08 · Status: built (C1a…C5f), closed 2026-12-09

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
| ID   | Decision                                                                                                                                                                                                                                                                            | Source                     |
|------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------------------|
| P-1  | Branch `feat/b-08-categories` (renamed local B-03 branch; carries `178f876`)                                                                                                                                                                                                        | Owner                      |
| P-2  | Docs commit `b8049fb`: B-03 closed, B-08 open, MSE 21 Q10 Depends, MSE 29 texts, ADR-0013                                                                                                                                                                                           | Owner, MSE 28 Q6           |
| P-3  | Fixed ids: `sys-fees`, `sys-other-expense`, `sys-other-income`, `def-food`, `def-transport`, `def-shopping`, `def-entertainment`, `def-salary`; stored `name` = key (P-9)                                                                                                           | Owner, MSE 29 Q1           |
| P-4  | `CategoryName`: trim, 1..50 code points (AC-13.7); uniqueness case-insensitive per type over non-deleted rows + defaults' ar and en text                                                                                                                                            | Owner, MSE 29 Q1           |
| P-5  | AC-13.2 here = domain (I-10) + store `watchActive(type)`; record-income UI in B-09                                                                                                                                                                                                  | Owner                      |
| P-6  | Delete custom = category tombstone + its non-deleted budget tombstones, one outbox row, no transaction write; default → typed failure                                                                                                                                               | ADR-0013                   |
| P-7  | Effective category = typed Drift expressions `effectiveCategoryJoin` and `effectiveCategoryId` in `lib/data/drift/effective_category.dart`; no raw SQL constant (drift AGENTS rule: no concatenation), no view, no schema change                                                    | ADR-0013, owner 2026-12-08 |
| P-8  | User-doc writer moves to `lib/data/auth/user_document_writer.dart` (create-if-absent `runTransaction`, no `baseCurrency`); legacy auth repo calls it through a `lib/core` provider                                                                                                  | MSE 29 W4, A4              |
| P-9  | Stored keys: `fees`, `otherExpense`, `otherIncome`, `food`, `transport`, `shopping`, `entertainment`, `salary`; ARB keys `categoryDefault<Key>`                                                                                                                                     | MSE 29 Q1, Q2              |
| P-10 | AC-01.6/AC-01.7 landing: a signed-in user with no active wallet who leaves an auth screen lands on `walletsScreen` with the create sheet open; otherwise `homeScreen`                                                                                                               | MSE 29 Q8                  |
| P-11 | Reserved names: the feature passes the defaults' ar and en ARB text per type to the domain validator as data (no Flutter in `lib/domain`)                                                                                                                                           | MSE 29 Q1                  |
| P-12 | Hook: `ensureDefaultCategoriesProvider` in `lib/core/providers`, after `databaseProvider`, one `UnitOfWork.run`, outbox row only for inserted rows; user-doc ensure best-effort, typed result                                                                                       | MSE 29 Q3, W4              |
| D3   | `sessionHooksProvider` listens to `ensureDefaultCategoriesProvider` (local; an error propagates → MSG-16 + retry) and `ensureUserDocumentProvider` (online; typed failure = data), two providers so an offline `runTransaction` never delays seeding; `goRouterProvider` watches it | Owner 2026-12-08           |
| D4   | `landingAfterAuth(probe)`: the wallet probe waits for the current uid, bounded 5 s (`walletProbeTimeoutProvider`); any probe error → `homeScreen`                                                                                                                                   | Owner 2026-12-08           |
| D5   | `/walletsScreen?create=1` (`createWalletQueryKey`) opens the add sheet once, post-frame                                                                                                                                                                                             | Owner 2026-12-08           |
| D6   | Fallback user name `FinTrack User` (stored, never shown); `photoUrl` only when non-null; email key always present                                                                                                                                                                   | Owner 2026-12-08           |
| D7   | Display order: def-food, def-transport, def-shopping, def-entertainment, sys-fees, sys-other-expense · def-salary, sys-other-income · then custom by lowercased name, ties by id                                                                                                    | Owner 2026-12-08           |
| D8   | The add sheet has no type picker; type = current tab                                                                                                                                                                                                                                | Owner 2026-12-08           |
| D9   | Delete only on custom rows, with confirm; `notFound` → no message; `isDefault` → MSG-16                                                                                                                                                                                             | Owner 2026-12-08           |
| D10  | Seeding error → MSG-16 + retry (invalidates `ensureDefaultCategoriesProvider`)                                                                                                                                                                                                      | Owner 2026-12-08           |
| D11  | Create = one `UnitOfWork.run` (activeNames + validate + create)                                                                                                                                                                                                                     | Owner 2026-12-08           |
| D12  | Reserved names = default texts in ar and en (`lookupAppLocalizations`)                                                                                                                                                                                                              | Owner 2026-12-08           |
| D13  | Settings › Categories `ListTile` in `AppPreferencesSection`, `pushNamed(categoriesScreenName)`, no cross-feature import                                                                                                                                                             | Owner 2026-12-08           |
| D14  | `/categoriesScreen` top-level route outside the shell                                                                                                                                                                                                                               | Owner 2026-12-08           |

### Parts (as built; contract → implementation; 629 → 702 tests)

| Part | Layer        | Scope                                                                               | Tests   | Commits                                            |
|------|--------------|-------------------------------------------------------------------------------------|---------|----------------------------------------------------|
| C1a  | domain       | `Category`, `CategoryType`, `SystemKey`, `CategoryName`, `defaultCategories`        | #1–#7   | `f25db57`, `206b765`                               |
| C1b  | domain       | `validateNewCategory`, `categoriesOffered`, `displayCurrencyOf`                     | #8–#14  | `bbbded3`, `6e2b79b`                               |
| C2a  | domain       | `CategoryStore` port                                                                | —       | `55ad93e`                                          |
| C2b  | data         | `CategoriesWriter`, `DriftCategoryStore`                                            | #15–#22 | `2a40f32`, `d37cffe`                               |
| C3a  | domain       | `deleteCustom` port, `DeleteCategoryResult` (+ 1-line data stub)                    | —       | `8f0cc5f`                                          |
| C3b  | data         | `tombstoneWithBudgets`, `effectiveCategoryJoin`, `effectiveCategoryId`              | #23–#31 | `bfac6d5`, `15b760a`                               |
| C4a  | domain       | `UserDocumentGateway` port, `EnsureUserDocumentResult`                              | —       | `c45f8ef`                                          |
| C4b  | data         | `FirestoreUserDocumentWriter` create-if-absent                                      | #32–#36 | `353ef6f`, `339172a`                               |
| C4c  | core         | `ensureDefaultCategoriesProvider`, `ensureUserDocumentProvider` and store providers | #37–#41 | `109d005`, `2513ec9` (amendment #41), `20c9b50`    |
| C4d  | legacy auth  | Sign-up and Google sign-in call `UserDocumentGateway`                               | #42–#43 | `1b78448` (held the implementation too), `035149c` |
| C4e  | core         | `landingAfterAuth`, `activeWalletProbeProvider`, `sessionHooksProvider`             | #44–#50 | `7554a28`, `deab55e` (amendment), `6519493`        |
| C4f  | presentation | `WalletsScreen` opens the add sheet from `?create=1`                                | #51–#53 | `64fdbc6`, `6fb372a`                               |
| C4g  | core         | Router wiring (feat only)                                                           | —       | `2c27ef9`                                          |
| A12  | tools        | Versioned git hooks (MSE 30 A12)                                                    | manual  | `687dc5d`                                          |
| C5a  | core, l10n   | ARB texts, `categoryIdProvider`, route constants (feat only)                        | —       | `4b1324f`                                          |
| C5b  | presentation | `categoryDisplayName`, `reservedCategoryNames`, `categoryFieldErrorText`            | #54–#57 | `40586df`, `31a6c18` (amended)                     |
| C5c  | presentation | `orderForDisplay`, `categoriesProvider`, `CategoryActions`                          | #58–#64 | `03a7b87`, `8ba2b04`                               |
| C5d  | presentation | `CategoriesScreen`, `AddCategorySheet`, `confirmDeleteCategory`                     | #65–#72 | `b62d6c4`, `db40014`                               |
| C5e  | presentation | Settings › Categories entry                                                         | #73     | `aa3a1b4`, `6e50d47`                               |
| C5f  | core         | `/categoriesScreen` route (feat only)                                               | —       | `235c5bb`                                          |

### Commit order
`docs(B-08): plan` → C1 contract → C1 impl → C2 … C5 (contract commits hold tests only, G-10) → `docs(B-08): close` (progress, lessons, plan as built, ADR-0012 records, MSE 30) → PR (title `feat(B-08): categories and sign-up seeding`, G-5).

### Risks and questions
| #  | Item                                                                                                                                                                                                                          |
|----|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| R1 | I-12 is local only: two devices can create "Coffee" offline with different ids → duplicate names after sync. MSE question Q9 (accept, or B-18 merge rule)                                                                     |
| R2 | C4 user-doc writer needs a Firestore fake for tests; no fake package in `pubspec.yaml` (dependency needs owner approval) or a port + hand-written fake. Resolved: port + hand-written fake, no new package (owner 2026-12-07) |
| R3 | Every later transaction read path must use the P-7 fragment (ADR-0013 Negative); B-09+ prompts must name it (05 OI-32)                                                                                                        |
| R4 | Rules v2 not deployed until B-15: categories reach Firestore only then                                                                                                                                                        |
| R5 | No automated test covers the real `/categoriesScreen` route in `RouteGenerator` (C5f is feat only) or the list-stream error path; manual check covers the route (05 OI-32)                                                    |
