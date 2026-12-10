# ADR-0012 — Reference rates from the Bank of Israel provider, fetched in windows

Status: Accepted · 2026-12-09 · Decider: Fadi Abd AlJawwad
Amends: ADR-0005 (Fetch bullet), ADR-0006 (source of ILS and JOD), ADR-0011 (Rules bullet, Push bullet, Verification "501 rows → 2 outbox rows"). Source: B-03 spike N-5 (N5-1..N5-7, R21), MSE 27, MSE 28 rounds 1–9.
Drivers: write-once rows (I-21), convergence across devices (AC-14.4), R-03 lookback, BR-18 (one refresh per day), BR-24, Spark write quota.

## Context
ADR-0005 and ADR-0006 fetch USD-based ILS and JOD from Frankfurter v2 `/v2/rates` (blended), with "missing historical dates fetched as one range request". Spike B-03 (2026-12-07..09) observed:
- Blended rows are revised after publication (N5-4: ILS of the last 4 dates changed within 2 days) and weekend rows are synthetic carry-forward values. Revisions conflict with write-once rows (I-21, ADR-0011).
- Blended JOD is the official peg; every JOD provider rate is `excluded`.
- Provider BOI (`/v2/providers/BOI/rates`) publishes ILS and JOD (JOD market rate 0.70891–0.70912), Mon–Fri, history from 2000-01-03 (R05). N5-4: 0 of 6632 BOI rows changed over 2 days (CDN MISS). R21: ILS and JOD present on the same 6592 dates. Longest observed gap 6 days (Passover).
- The latest row can be up to 3 calendar days old (weekend + same-day publication: read Monday 12-07, last BOI row 12-04); CDN `max-age=86400, stale-while-revalidate=86400`.
- A single provider returns a carry-forward row dated before `from`; `from > to` and pre-coverage ranges return `200 []`.
- A watermark (max or min stored date) misses back-dated transactions and lagging rows (MSE 28 rounds 2–4).

## Alternatives
| Option | For | Against |
|---|---|---|
| A. Blended `/v2/rates` (ADR-0005/0006 as is) | A row every day; long history | Revisions break write-once; synthetic weekend rows erase the "no publication" signal; JOD = peg only |
| **B. Provider BOI** | Rows did not change (N5-4); published dates only; ILS official representative rate; JOD from source (ADR-0006 intent) | Single point of failure; Mon–Fri only; latest row up to 3 calendar days old |
| C. Provider PMA | Region's central bank | History from 2020-09-01; `publishes_missed: 1`; longer lag; JOD fixed 0.709 |

Fetch strategy: watermark (max-only or max+min) was rejected: it never back-fills before the first stored date and skips a lagging row when advanced to `to`. Full history on first sign-in was rejected: ≈13k documents per owner on day one (most of Spark's 20k writes/day).

## Decision
B, with these rules.
1. **Source.** `GET /v2/providers/BOI/rates`, base USD, quotes ILS and JOD, explicit `from` and `to`. One provider; no fallback (a fallback is a new ADR). `to` is always explicit, so the URL changes daily (CDN cache).
2. **Daily fetch (stateless).** At most once per day (BR-18): window `[today − 7, today]`. No stored watermark. Local insert of an existing (date, currency) is ignored, so only new rows reach the outbox.
3. **On-demand windows.** A needed date `d` for currency `c` is covered iff a stored row exists in `[d − 7, d]` (R-03). Not covered → fetch `[max(d − 7, floor), d]`, `floor` = 2000-01-03; `d < floor` → no fetch, rate unavailable. Overlapping windows of one operation merge into one request. Uncovered dates retry at the next daily refresh.
4. **Mapper.** Rows dated outside `[from, to]` are dropped. The client never sends `from > to` (guard + typed failure). `200 []` = zero rows, success. Each row: `PerUsdMicros.parse(rateText(n))`; an invalid row is skipped and logged.
5. **Gaps.** Only published dates are stored; weekends and holidays stay empty (ADR-0005 unchanged). R-03 lookback covers them.
6. **Rules (amends ADR-0011).** `create` as in ADR-0011. `allow update: if isOwner(userId) && stamped() && validRate(request.resource.data, rateId) && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['serverUpdatedAt'])` (an identical re-write from a second device succeeds; `stamped()` pins `serverUpdatedAt` to `request.time`, so no client value is accepted); `delete` denied.
7. **Push (amends ADR-0011).** One write per rates outbox row (a rejected batch does not name the failing write; billing is per document). Rates rows never share an outbox row with another collection. On a terminal rejection, outside `UnitOfWork.run`, `get` the remote document:
   - exists, `perUsdMicros` differs → in one `run`: overwrite the local row with the remote value and delete the outbox row; debug log; no banner (server wins, MSE 27 D1);
   - exists, value equal → the rejection was the document shape (client bug) → Needs attention + MSG-09;
   - absent → Needs attention + MSG-09.
   - the `get` itself fails with a transient code (rule 7 of ADR-0010: offline, `unavailable`, `deadline-exceeded`, `unauthenticated`, `resource-exhausted`) → no classification, no banner; the row stays first in the outbox and the cycle stops, as for any transient error. Any other `get` failure → Needs attention + MSG-09 (never an endless retry).
   Needs attention action for a rates row: **discard only** (no edit: I-21; no retry: deterministic). Discard deletes the outbox row only; the local rate row stays.
   The first branch (remote differs → removed without a banner) is an exception to the literal text of BR-24. Spec change, owner approval: BR-24 note "except a reference rate whose key the server already holds with a different value (ADR-0012)", and a `[PROPOSED]` AC under US-14: "Given a reference rate was saved on this device, when the server rejects it because it already holds a different value for that date and currency, then the device uses the server's value, no banner is shown, and nothing appears in Needs attention."
8. **Guard against mapping bugs.** The primary guard is a test, not runtime logic: an emulator test feeds the exact document built by the B-12 rates mapper/DTO to the rules. No runtime circuit breaker on rates push (it would add persisted state for a bug class the test catches before release).
9. Unchanged from ADR-0005: USD pivot, R-02b conversion, "outdated" = last successful refresh more than 3 days ago (BOI lag does not trigger it).

## Consequences
Positive: rows are immutable at the source, so write-once holds and all devices store the same value; no synthetic weekend data; JOD is a market rate from the source; cost ≈ 10 documents per business week (5 dates × 2 currencies) plus 10–12 per distinct back-dated week.
Negative:
- Single provider: an outage or a dropped currency makes conversions "unavailable" after the R-03 window, then "outdated" (spec already handles both).
- A late BOI revision of a stored date is never picked up (insert-or-ignore); historical conversions stay stable. N5-4 covers a 2-day window only.
- A 6-day holiday gap makes R-03 return `approximate` (5–7 days) for the last dates of the gap; margin before `unavailable` is 1 day.
- Rates rejected for a client bug stay local-only until another device writes that key. The banner appears once per key, but a systematic mapping bug rejects every new key: one new Needs attention entry per business day (plus one per back-dated window) until a fixed release ships. Accepted because rule 8's test catches this class before release.
- BR-24 gains a documented exception (rule 7, first branch).
- Push has a rates-specific branch (`get` + compare).

## Verification
Unit (fake clock, recorded fixtures from `b03/responses/`, reused in B-12):
- daily fetch requests `[today − 7, today]` with explicit `to`; a second fetch the same day sends nothing;
- covered/uncovered check at `d − 7` and `d − 8`; `d < floor` → no request; two overlapping windows → one request;
- mapper drops the carry-forward row before `from`; `200 []` → no rows, success; `from > to` → typed failure, no request;
- a 6-day gap (Passover fixture) → `approximate`; an 8-day gap → `unavailable`;
- 600 fetched rows → 600 outbox rows, none mixed with another collection.
Emulator (rules):
- valid create allowed; identical re-`set` allowed; identical re-`set` with `serverUpdatedAt` ≠ `request.time` denied; re-`set` by another uid denied; changed `perUsdMicros` denied; delete denied; the exact document built by the B-12 mapper/DTO allowed.
Push (fake gateway):
- rejected, remote differs → local = remote, outbox row gone, no banner;
- rejected, remote equal → Needs attention + MSG-09;
- rejected, remote absent → Needs attention + MSG-09;
- rejected, `get` fails `unavailable` → row still first in the outbox, cycle stopped, no banner, no Needs attention;
- discard → outbox row gone, local rate row kept.
