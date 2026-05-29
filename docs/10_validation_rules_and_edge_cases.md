# 10 — Validation Rules & Edge Cases

A comprehensive list of guards, silent fallbacks, and edge-cases discovered
while reading the Flutter source. Every entry is **either** preserved as-is
in the migration, **or** marked Δ (deliberate change). No silent improvements.

## 1. Active validations (preserved)

| # | Rule | Where | Migration target |
|---|------|-------|------------------|
| V-01 | **Comment required to Close a reserved table** | `_handleClose:3586-3594` | `POST /api/tables/{code}/close` returns `422 Unprocessable Entity` if `comments` empty |
| V-02 | Reset shows a confirmation dialog (Yes / No) | `_showResetConfirmation:2666` | UI-only; backend endpoint always proceeds |
| V-03 | Dynamic-table empty name → `"WC-<N+1>"` | `_showAddDynamicTableDialog:2087-2092` | Backend computes the default if `name` missing |
| V-04 | Date-picker `firstDate`/`lastDate` cross-validation | `_selectFromDate/_selectToDate` | Backend rejects `from > to` with `400` |

## 2. Silent fallbacks (preserved)

| # | Behaviour | Where | Migration |
|---|-----------|-------|-----------|
| F-01 | `int.tryParse("")` → `null` (no error shown) | `_handleReserve/_handleAssign` | Pydantic schema: optional fields with `coerce` |
| F-02 | `text.trim().isEmpty ? null : text.trim()` for `tableNumber` | both handlers | Backend mirrors |
| F-03 | `_loadTableState` catches any JSON error and logs to console | `_loadTableState:460` | Backend Mongo loader logs and continues |
| F-04 | Backwards-compat reading old waiting-time format (seconds only, no timestamp → now) | `report_screen._loadWaitingTimes:108` | Import script handles |

## 3. Quietly missing validations (preserved as gaps)

| # | Missing rule | Risk |
|---|--------------|------|
| G-01 | `adult`, `children` accept negative values | Hostess error; trivial Δ |
| G-02 | `tableNumber` is not unique across tables | Two tables can carry the same label |
| G-03 | Adding a dynamic table never checks `id` collision | Two `"WC-3"` are possible if user typed it |
| G-04 | `comments` length is not bounded | Theoretical DoS via huge string |
| G-05 | `_searchController` text is **not sanitised** for SQL/Mongo — not a concern in Flutter (no DB query), but **the migration must escape it** before regex-matching server-side |
| G-06 | Multiple `setState` calls don't batch — relies on Flutter scheduler | Already noted in performance section |

For the migration we **preserve** G-01 through G-04 to maintain parity, but
**we WILL fix G-05** because it becomes a real injection vector in the new
stack. The fix is escaping, not adding new behaviour, so it's not a Δ to the
user-visible product.

## 4. Edge cases by workflow

### 4.1 Pre-breakfast tag flow

- ✅ Tap an **occupied** table while breakfast hasn't started → no-op (the
  `onTap` early-returns because `isAvailable == false`, line 2144).
- ✅ Multi-select 100 tables, then check a category → assigns to all 100
  tables, then selection is cleared.
- ✅ Toggle category off when only some selected tables have it → tristate
  removes the category from all of them.

### 4.2 Reserve flow

- ✅ Reserve with all fields empty → table is reserved with `null`
  everywhere except `waitingStartTime`.
- ✅ Reserve while `_searchController` has text → the new reserved table
  may or may not be visible depending on the search; this is fine.
- ✅ Reserve a dynamic table → works identically; the table persists.

### 4.3 Assign flow

- ✅ Assign a reserved table that has been waiting > 24h → waiting session
  records the full duration in seconds.
- ✅ Assign with `adult` blank → falls back to previously-set value (because
  of the `?? _currentTable.adult` fallback at line 3565).
- ⚠ If `waitingStartTime` is somehow `null` on a reserved table (data
  corruption), `_saveWaitingTime` is **not** called (line 2849). Migration
  parity: backend `assign` endpoint also skips waiting-session insertion if
  `waiting_start_time is None`.

### 4.4 Close flow

- ✅ Close with empty comment → error shown, table state unchanged.
- ✅ Close with whitespace-only comment → error shown (because `.trim()` is
  empty).
- ✅ Close a dynamic reserved table → removed from list.
- ⚠ Closing **does not** produce a waiting session — the time spent waiting
  is lost. The hostess might want this captured later (Δ candidate; not v1).

### 4.5 Clear flow (inline footer button on occupied cards)

- ✅ Always available on occupied cards (no validation).
- ⚠ Does not write a waiting session for the elapsed occupied time. The
  Reassign / Reserve-from-Occupied paths *do* write one. This asymmetry is
  documented (Risk R-02) and **preserved** in migration unless changed.

### 4.6 Reassign / Reserve from Occupied

- ✅ Saves a `"<seconds>:<ISO>"` entry under `waitingtime_<id>` (the buggy
  key prefix). Migration fix: same data goes into `waiting_sessions` with
  `type="occupied"`.

### 4.7 Dynamic table

- ⚠ Adding a dynamic table with id `R#005` would create a second card with
  the same id as a regular table. Card lookup by id fails (uses
  `indexWhere(t.id == updated.id)` which returns the **first** match —
  always the regular one). Migration: enforce `code` uniqueness in Mongo
  (already in the schema).
- ⚠ Dynamic tables never gain a `section` and are routed to the NR bucket.
  If the user names one `"R#103"`, it's still sorted as a regular table
  (because section 1 starts at R#104), but the section bucketing logic
  doesn't place it in any section (none of the ranges match), so it falls
  out of the regular grid entirely. We accept this oddity.

### 4.8 Reset

- ✅ Clears everything except waiting-session history.
- ✅ Confirmation dialog protects against accidental clicks.
- ⚠ Tap "No" — dialog closes, no-op.
- ⚠ Tap "Yes" — irreversible, no undo. (Δ candidate: soft-undo via 5-second
  toast — not v1.)

## 5. Timer edge cases

| # | Edge case | Behaviour |
|---|----------|-----------|
| T-01 | App is backgrounded for 10 min, then resumed | Timer continues from the persisted `occupiedTime` / `waitingStartTime` → display is correct because it's computed from absolute times |
| T-02 | Device clock changes (DST, NTP correction) | The display jumps. Migration: server uses UTC throughout; client uses `Date.now()` — same caveat |
| T-03 | Table is occupied at 23:59 and reassigned at 00:01 next day | Waiting session recorded with seconds = ~120; `timestamp` = the end-time (00:01 next day) → it shows up in the **next** day's report |
| T-04 | Two reservations on same table in same second | `waitingStartTime` is overwritten; no waiting session is generated until the next assign/reassign — old start time is lost. Preserved in migration |

## 6. Search edge cases

See §06 §3 for the full set. Briefly:

- Typing `0`, `r`, `#` → matches many tables (substring behaviour).
- Mixed-case input → handled.
- Special characters (`*`, `?`) → treated as literal substrings (not regex)
  in Flutter. **Migration:** backend search must `re.escape` the input
  before any regex use, OR use Mongo `$text` index (case-insensitive,
  word-tokenised — slightly different semantics; default to `re.escape` +
  `$regex` for parity).

## 7. Concurrency edge cases (new in migration)

Because two hostess devices can be open simultaneously, the backend MUST
guard against:

| Race | Mitigation |
|------|-----------|
| Two devices reserve the same table simultaneously | Optimistic concurrency: `update_one({code, version: v}, $inc version)` |
| Device A clicks "Assign" while device B has already cleared the table | Service returns `409 Conflict` with current state; client refetches |
| Device A toggles filter while device B toggles | `app_state` updates are last-writer-wins with `updated_at`; debounced PATCHes |
| Two devices add a dynamic table with the same name | `code` is UNIQUE; second insert returns `409` |

## 8. List of risks promoted from edge cases

Edge cases marked ⚠ above are tracked in §11 (Risk Analysis). The most
impactful are:

- **R-01** — waiting sessions split across two key prefixes (bug)
- **R-02** — inline Clear loses occupied duration (preserve or Δ?)
- **R-03** — race conditions in multi-device usage (new)
- **R-04** — non-unique table codes after migration if not seeded carefully
- **R-05** — DST / clock jump anomalies in elapsed time
