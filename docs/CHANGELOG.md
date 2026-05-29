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

### Δ-01 — Dual-mode architecture (Local + API/POS)

- **Reason / customer approval**: Customer requires future POS integration
  via two-way WebSocket sync. Architecture must support both local
  (direct table management) and API-driven modes via a configuration flag.
  Approved 2026-02.
- **Flutter behaviour**: Tables are hardcoded locally; no external data source.
- **Migration behaviour**: Provider/Strategy pattern with two implementations:
  `LocalProvider` (Phase D, now) and `APIProvider` (future). A `table_source`
  config flag (`"local"` | `"api"`) selects the active provider. The service
  layer and frontend are mode-agnostic.
- **Risk register link**: N/A (new capability, not a parity break).
- **Full spec**: `/app/docs/21_dual_mode_architecture.md`

### Δ-02 — Phase D' Bulk Table Management (CRUD + CSV/XLSX)

- **Reason / customer approval**: Customer chose Option γ (CRUD + bulk
  CSV/XLSX import). Approved 2026-02. Design refined 2026-05.
- **Flutter behaviour**: Tables are hardcoded in `main.dart` (lines 107-294).
  No runtime CRUD for regular tables.
- **Migration behaviour**: Full CRUD on `/api/tables` + CSV/XLSX bulk import.
  Manager-only `/admin/tables` frontend page. Deletion requires `?force=true`
  if table status is not `available`. No audit log.
  **Design refinement (2026-05)**: `is_dynamic` and `categories` are excluded
  from the CRUD/import payloads. Rationale: admin CRUD creates permanent
  tables only (`is_dynamic` is always `false`); dynamic tables are an
  operational concept (hostess creates them during service via the "+ Add
  Extra Table" flow). Categories are per-session data (hostess assigns
  before each breakfast, cleared on reset); they don't belong in a
  floor-plan import. Both fields retain their existing write paths
  (Phase D's `POST /api/tables` for dynamic creation, Phase D's
  `POST /api/tables/categories/bulk` for category tagging).
- **Risk register link**: N/A (new capability).

### Δ-03 — Documentation hierarchy standardization

- **Reason / customer approval**: Customer requested standardized documentation
  ecosystem for multi-agent development. Approved 2026-02.
- **Flutter behaviour**: N/A (infrastructure change).
- **Migration behaviour**: Introduced document hierarchy with explicit
  responsibilities: `README.md` (entrypoint), `PRD.md` (product baseline),
  `AGENT_HANDOFF.md` (operational continuity), `SOURCE_OF_TRUTH.md`
  (document ownership). Clear separation between long-term stable knowledge
  and short-term operational state.
- **Risk register link**: N/A (process improvement).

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

### Δ-04 — Card design specification (colors and category coding)

- **Reason / customer approval**: Customer provided Flutter reference
  screenshots and specified exact card format, color coding, and category
  priority rules. Approved 2026-05.
- **Flutter behaviour**: Cards use a grey palette when no category is assigned.
  Category assignment tints the card background and adds a colored border
  (priority: VIP green > Email orange > Complain yellow). Internal elements
  (badge, "+", text, "Waiting" bar, "Clear" bar) never change color.
- **Migration behaviour**: Exact parity. Full spec in
  `/app/docs/22_card_design_spec.md`.
- **Risk register link**: N/A (visual parity, no behaviour change).
