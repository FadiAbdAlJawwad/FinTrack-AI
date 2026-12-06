# Implementation Plan — B-20 Kernel hardening (rates)

Backlog: 05 §7 B-20 · Closes: OI-6, OI-9 (OI-5 is closed by B-12) · Scope source: MSE doc 21 (MSE-3, MSE-5, MSE-7) · Owner approved: 2026-12-05 (D1–D4)

## Research

### Sources
| Item                         | Where                                                                                       |
|------------------------------|---------------------------------------------------------------------------------------------|
| Bounds, parse steps          | ADR-0009 Decision + Verification; ADR-0007 Decision (half-up, no `double`)                  |
| Invariant                    | `03-domain` I-21; new row I-28 (rate text) lands in H6                                      |
| `validate` API               | MSE doc 21, MSE-3 (types, `parse` maps `RateBoundError`, `lib/data/AGENTS.md` folder rule)  |
| Grammar                      | MSE doc 21, MSE-5 (Z3: keep lenient code), MSE-7 (test table, I-28 text)                    |
| Open items                   | 05 §9 OI-5, OI-6, OI-9                                                                      |

### Files involved
| File                                         | Change                                                       |
|----------------------------------------------|--------------------------------------------------------------|
| `lib/domain/rates/per_usd_micros.dart`       | `validate` + types (H4 stubs, H5 body), cap, Z4, Z5          |
| `test/domain/rates/per_usd_micros_test.dart` | renames + characterization (H1–H3), red tests (H4)           |
| `docs/03-domain.md`                          | I-28 row + subsection (MSE-7 text, verbatim)                 |
| `lib/data/AGENTS.md`                         | new; one-line folder rule (MSE-3 text, verbatim)             |
| `docs/05-gap-analysis.md`                    | §7 B-20 status; §9 OI-6, OI-9 closed                         |

### Code facts (`main` `d169d66`) [D]
| # | Fact                                                                                                              | Effect                                                                 |
|---|-------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------|
| 1 | Z5 confirmed: branch `whole.isEmpty && fraction.isEmpty` is unreachable and returns `empty`, not `malformed`      | Removed in H5; characterization tests prove no behavior change         |
| 2 | Z4: four `RegExp` built per call (two identical patterns + `^0+`)                                                 | `static final` fields in H5                                            |
| 3 | Factory `PerUsdMicros(int)` and `parse` each check the bound                                                      | Both delegate to `validate` (P-3)                                      |
| 4 | `lib/data/AGENTS.md` does not exist                                                                               | Created in H6                                                          |
| 5 | Cap applies before `trim` (I-28 step 1)                                                                           | Whitespace-only text longer than 32 → `malformed`, not `empty` (P-4)   |

### Kernel re-review (OI-6; new IDs) [I, code reading 2026-12-05]
| ID   | Severity | Finding                                                                                                                       | Home                          |
|------|----------|-------------------------------------------------------------------------------------------------------------------------------|-------------------------------|
| KR-1 | Medium   | `Money` bound is an `assert` only: release builds accept \|minor\| > 10^12; `plus`/`minus` can exceed it silently              | MSE question (behavior change) |
| KR-2 | Low      | `parseMoney`: `RegExp(r'^0+')` built per call; no length cap before `trim` and regex                                          | MSE: OI row (P-6)             |
| KR-3 | Low      | `LocalDate.toIso8601String`: negative-year branch is dead (year is 1..9999)                                                   | MSE: OI row (P-6)             |
| KR-4 | Info     | `convert` does not tie `fromRate`/`toRate` to their currencies; a wrong pairing is undetected                                 | MSE: OI row for B-12          |
| —    | —        | `ExactAmount`, `CurrencyCode`: no finding                                                                                     | —                             |

## Plan

### Decisions
| #   | Decision                                                                                                                                                       | Source                    |
|-----|----------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------|
| P-1 | Scope = MSE-7 items 1–7. The only behavior change is the 32-character cap                                                                                      | MSE doc 21                |
| P-2 | Grammar stays lenient (trim, `.5`, `1.`); `03-domain` documents the code                                                                                        | MSE-5 (Z3)                |
| P-3 | `validate(int)` is the only bound check: `parse` maps `RateBoundError` with an exhaustive switch; the factory throws `ArgumentError` on `RejectedRate`            | MSE-3; ADR-0009           |
| P-4 | Cap = `text.length` (UTF-16 code units) > 32, checked before `trim` → `malformed`                                                                              | MSE-7 item 5; I-28 step 1 |
| P-5 | Contract split into parts H1–H4 (≤ 8 tests each); H5 implementation; H6 docs. Prefix H avoids the Q24 collision with P-/I-/R- IDs                               | Owner D1                  |
| P-6 | KR-2, KR-3 are not fixed here; the diff stays in `lib/domain/rates`                                                                                             | Owner D2                  |
| P-7 | A test name cites the ADR that decides the asserted rule (Y4): ADR-0009 for l.39, 52, 59, 66, 73, 80, 87, 94, 101, 108, 115; ADR-0007 for l.21, 46, 122; I-28 for l.129; l.5 keeps I-21. Z2: l.39 says 9 digits | MSE-7 item 3              |
| P-8 | A failing characterization test records the actual result in the test and the doc; behavior changes only if the case is unsafe                                 | MSE-7                     |

### Parts
| Part | Layer  | Files                                   | Tests                                                                                      | Depends on | Commit subject                                                       |
|------|--------|-----------------------------------------|--------------------------------------------------------------------------------------------|------------|----------------------------------------------------------------------|
| H1   | domain | test file                               | renames (P-7) + 7 green: `' 1.5 '`, `'\t1.5\n'`, `' 1.5'`; `''`, `'   '`; `'.5'`; `'1.'`      | —          | `contract(B-20): H1 renames and trim, empty, lenient forms`          |
| H2   | domain | test file                               | 6 green: `'-1'`, `'-0'`, `'-.5'` → `nonPositive`; `'-'`, `'-.'`, `'- 1'` → `malformed`      | H1         | `contract(B-20): H2 sign forms`                                      |
| H3   | domain | test file                               | 7 green: `'+1'`, `'1e-7'`, `'0x10'`, `'1 .5'`, `'1,5'`, `'١'` → `malformed`; 32-char cap boundary | H2         | `contract(B-20): H3 rejected forms and cap boundary`                 |
| H4   | domain | `per_usd_micros.dart` (stubs), test file | 6 red: `validate` 0, −1, 1, max, max + 1; 33-char cap                                     | H3         | `contract(B-20): H4 validate stubs and cap test`                     |
| H5   | domain | `per_usd_micros.dart`                   | none changed; all green                                                                    | H4         | `feat(B-20): H5 validate, length cap, parse cleanup`                 |
| H6   | docs   | `03-domain`, `lib/data/AGENTS.md`, 05, `progress.md` | —                                                                             | H5         | `docs(B-20): H6 I-28 rule, data folder rule, close OI-6 OI-9`        |

All tests go in `test/domain/rates/per_usd_micros_test.dart`; new test names start with `I-28` (MSE-7). H1–H4 are owner commits (G-10). Gate at H5 and H6: format 0, analyze clean, all pass. Diff estimate: about 60 lines in `lib`, 200 in `test`.

### Exemplar
`lib/domain/money/parse_money.dart` (top-level `final RegExp`); `ParsedRate`/`InvalidRate` for `==`/`hashCode` of the new result types.

### For MSE (listed, not decided)
KR-1; OI rows for KR-2, KR-3, KR-4; F2 (`formatMoney` without locale); Q22–Q24; CI PR-title check (G-5 failed twice); gate skipped twice before commits (lessons 2026-11-28, 2026-12-05 (d)).
