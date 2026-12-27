# Progress — B-10 Transfers and fees (US-06)

Read first, update last. One page, four sections, current story only. Stage status lives in `05-gap-analysis.md` §7 (not here). When a story is merged: move durable decisions to an ADR or `lessons.md`, then empty this file for the next story.

Story: B-10 · Branch: `feat/b-10-transfers` · Plan: `docs/work/B-10-plan.md` · Updated: 2026-12-26

## Done
- B-09 closed: merged as `a60e512` (PR #53, squash title correct, G-5 held); `hub` synced; branch deleted.
- Block opened: progress reset; 05 §7 B-10 doing, B-10 and B-11 rows per MSE 33 Q3; 05 §9 OI-37 (in B-10), OI-38 (also AC-06.3).
- MSE 32 Q-A and MSE 33 Q2 applied: 02 v1.10 AC-05.2 (drafts only), AC-05.13 (manual entry opens with Expense).
- Plan: 9 parts `B10-1`..`B10-9` (about 55 tests).
- B10-1 implemented: Transfer constructor guards (I-01, I-04, I-05, fee > 0 in the sent currency); 7 B10-1 contract tests pass; KR-2: one `Transfer()` case added to the B-09 `M2 #7` switch helper (compile only, owner 2026-12-14).
- B10-2 implemented: validateTransfer returns all field errors at once (P-8): same wallet → sameAsSource (AC-06.6), cross-currency received required (AC-06.7), fee blank or 0 → none (AC-06.4); 9 B10-2 contract tests pass.
- B10-3 implemented: checkOverdraft for Transfer uses sent + fee against the source balance (P-9, AC-06.8, R-11); received is not read; 3 B10-3 contract tests pass.
- B10-4 implemented: saveTransfer checks transfer, fee (P-7, I-06), stored rows (S5, I-07) and both wallets (I-05) before any write, and sets hasTransactions on both wallets in the same outbox row (OI-12); AC-06.5 rollback test passes; KR-1 extended to 5 B-02 tests (owner 2026-12-14).
- B10-5 implemented: DriftTransactionStore creates a transfer and its fee through saveTransfer (P-6, P-7) and rejects an Expense with transferId (P-5); watchAll returns transfers with their fee and fee rows as Expense(transferId) (M3); KR-3: B-09 #41 now expects the transfer row (owner 2026-12-15).
- B10-6 implemented: RecordTransfer validates, asks for MSG-06 when sent + fee exceeds the source balance unless confirmed, and creates the transfer in one UnitOfWork.run (AC-06.1, AC-06.2, AC-06.4, AC-06.6, AC-06.8); 5 B10-6 contract tests pass.
- B10-7 implemented: 7 transfer ARB keys (en, ar) for the B10-8 sheet; sameAsSource shows transferSameWallet (AC-06.6); the other transfer field errors reuse the B-09 texts (P-8); 2 B10-7 contract tests pass.
- B10-8a implemented: the add sheet type control has Expense, Income and Transfer; manual entry opens with Expense, a draft opens with no type and no Transfer (AC-05.13, AC-05.2, P-12, BR-07); a type change keeps the category only when it matches (I-10); the transfer layout shows source, destination, sent, fee, and received only across currencies (P-8); KR-4: B-09 sheet tests #66, #72, #73 follow OI-37 (owner 2026-12-19); 4 B10-8a contract tests pass.
- B10-8b implemented: the add sheet saves a transfer through RecordTransfer: same and cross currency, fee from the source wallet, same-wallet and missing received errors, MSG-06 when sent plus fee exceeds the source balance (AC-06.1, AC-06.2, AC-06.4, AC-06.6, AC-06.7, AC-06.8); 6 B10-8b contract tests pass.
- B10-9 implemented: the list and details show a transfer read-only: title from both wallet names, sent amount without sign, received only across currencies, fee when present (P-13); Income and Expense filters exclude transfers and the fee stays an expense row (P-14, BR-09, M3); no 'B10-9' stub remains; 5 B10-9 contract tests pass.
- Manual check (ar, en) 2026-12-26: OK (owner). Owner question: the received amount should be pre-filled from the exchange rate; this is AC-06.3, planned in the OI-38 story after B-12 (MSE 33 Q1).
- Close: plan as built (10 parts, 738 → 792 tests); 05 §7 B-10 done; 05 §9 OI-12, OI-37 closed, OI-31 updated (S5 done), OI-41 added; lessons (4 added, 1 stale entry removed).

## Decisions made in this story
- Owner 2026-12-14: P-1 story = B-10, branch `feat/b-10-transfers`; P-2 create only (AC-06.1, 06.2, 06.4..06.8), AC-06.9..06.11 in B-11; P-3 in B-10: S5 fix, full I-06 check in the writer (Fees category, transfer date), OI-12 transfer part (both wallets); S2 and R-fee (R-13) in B-11; P-4 Transfer is a third type in the add sheet; P-5 `Transfer` joins the sealed family, `Expense` gets an optional `transferId` (M3), a fee is created only through its transfer.
- MSE 33 (owner accepted 2026-12-14): Q1 a cross-currency transfer always needs the received amount in B-10 (no rate source before B-12; the new form does not call legacy `rateBetween`); AC-06.3 moves to the OI-38 story; Q2 OI-37 lands in B-10 because P-4 changes the type control; Q3 only the 05 §7 B-10 and B-11 rows change.
- Owner 2026-12-14: plan approved: P-6..P-14 (`docs/work/B-10-plan.md`), including KR-1 (P-11: two B-02 tests in `synced_writers_test.dart` get wallet rows, fee id `t1-fee`, category `sys-fees`).
- Owner 2026-12-14: AC-05.13 wording "can be changed to another type" (MSE 32 text said "Income"; Transfer is now a type in the same sheet).

## Next
- Gate on a clean tree → `git push -u origin feat/b-10-transfers` (pre-push runs the gate) → PR `feat(B-10): transfers and fees` (G-5, `pr-title` required); after merge `git push hub main`.

## Open questions
- MSE: OI-38 (rate pre-fill: AC-05.14, AC-05.15, AC-06.3) has no 05 §7 backlog row. Add one right after B-12?
- MSE Q9: I-12 is checked on one device only: two devices can create the same custom name offline with different ids, so both appear after sync. Accept, or a merge rule in B-18?
- MSE: the commit order slipped 4 times in B-08 (lessons 2026-12-09) and hooks skip tests on commit. Should pre-commit run the story's tests for `feat(` commits?
- MSE A16 (Q15): move the "Operations per collection" and "Outbox `keys` per collection" tables from `docs/work/B-02-plan.md` to the 04 sync section, then delete the plan file; waits for the MSE table text.
- MSE (OI-33): landing uses "no active local wallet" as the proxy for "new account" (P-10). An existing account without local v2 wallets (legacy data, or a new device before restore) lands on wallet creation, against AC-01.7 wording. Accept the proxy, or decide by Firebase `isNewUser` / account metadata?
