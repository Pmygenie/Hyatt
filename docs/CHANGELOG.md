# Changelog (deliberate Δ vs. Flutter parity)

> This file logs every **deliberate** behavioural change the React +
> FastAPI + MongoDB migration introduces relative to the Flutter v1.0.0+1
> reference. **Empty Δ list at Phase 1 — no behavioural changes proposed
> here.**

The migration's golden rule is **no business logic change without
explicit approval**. Anything that lands in the list below has been
explicitly approved by the customer.

## Format

Each entry includes:
- **ID** (sequential)
- **Title**
- **Reason / customer approval**
- **Flutter behaviour** (was)
- **Migration behaviour** (is)
- **Risk register link**

## Δ Entries (in chronological order)

_None yet._

## Implicit fixes (not Δ — they fix a bug that breaks parity itself)

These are technical fixes to make the migration possible at all; they
restore intended behaviour rather than change it. Documented for
traceability but not counted as Δ.

### IF-01 — Unify the two waiting-session key prefixes

- **Source**: Risk R-01 in `/app/docs/11_migration_risks.md`.
- **Flutter**: `_saveWaitingTime` writes to `waiting_time_<id>` with `|`
  separator; `_TableDialogState.saveWaitingTime` writes to
  `waitingtime_<id>` with `:` separator. The report only reads the first.
- **Migration**: Single `waiting_sessions` collection with a `type`
  discriminator (`"waiting"` for Reserved→Occupied; `"occupied"` for
  Occupied→Reserved/Reassign).
- **Effect on the hostess**: reports now correctly include all sessions
  (i.e. report numbers may **go up**). This is **intended correction**, not
  a parity break.

### IF-02 — Escape user input in server-side search

- **Source**: Risk R-12 / G-05.
- **Flutter**: Searches against in-memory `String.contains`; no escaping
  needed.
- **Migration**: Backend uses `re.escape(query)` before `$regex` to prevent
  injection. The matching set is **identical** to Flutter's `contains`
  semantics.

(End of file. New entries appended below.)
