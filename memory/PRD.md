# MyGenie Hostess — Product Requirements Document

> Living product baseline. Defines WHAT the product does and must do.
> For implementation progress, see `/app/memory/AGENT_HANDOFF.md`.
> For document responsibilities, see `/app/docs/SOURCE_OF_TRUTH.md`.

---

## 1. Origin

**Original problem statement (verbatim, abridged):**
"Phase 1 — Project understanding, architecture analysis & migration planning"
for the **MyGenie Hostess** Flutter restaurant table management app, to a
future stack of **React + Python + MongoDB**. The **golden rule** of the
migration: **no existing business functionality may be lost or changed
during migration**.

---

## 2. User personas

| Persona | Description | Frequency | Primary needs |
|---------|-------------|-----------|---------------|
| **Hostess** | Front-of-house staff; runs breakfast service | Daily, ~3-4h per service | Reserve/Assign/Close fast; visual scan of available tables; minimal taps |
| **Restaurant manager** | Oversees service, reviews waiting-time reports | Weekly | Reports (current-date, day-wise), exports (XLSX/CSV/PDF), bulk table management |
| **System admin** (future) | Seeds tables, manages users (if auth added) | Setup + ad-hoc | Seed scripts, configuration, restore |

---

## 3. Core requirements (stable — never changes)

1. **Feature parity** with the existing Flutter v1.0.0+1 app.
2. **Three-state table lifecycle** (Available / Reserved / Occupied) with
   the exact transitions documented in `/app/docs/03_table_state_machine.md`.
3. **Pre-breakfast multi-select category tagging** (VIP / Email / Complain).
4. **Filterable status tabs** (Not Arrived / Waiting / Seated) after breakfast
   starts.
5. **Search** across table IDs (formatted + raw), case-insensitive substring.
6. **Category filter chips** with OR logic.
7. **Dynamic (NR) tables** with custom names; auto-default `WC-<N+1>`.
8. **Mandatory comment** to Close a reserved table; preserved comments on
   occupied cards.
9. **Waiting time persistence** for analytics; preserved across resets.
10. **5-section grid** with the exact ranges (R#001-025, R#104-138, R#203-241,
    R#301-341, R#403-439); special horizontal layout for `Waiting` mode.
11. **Reports** with date-range filter (Current Date + Day Wise) + Excel
    export (matching layout & orange room cells).
12. **Responsive UI** across mobile portrait to 1920px landscape.
13. **All state persisted** (tables, breakfast flag, selected_tables,
    categories, active filter chips). Search query and mode tab are
    intentionally NOT persisted.

---

## 4. User-confirmed choices

| # | Question | Decision |
|---|----------|----------|
| 1 | Flutter source | GitHub: `Pmygenie/Hyatt.git` branch `NR_section` |
| 2 | Phase 1 deliverable | **Documentation only** |
| 3 | Auth & multi-user | **Defer** — document both options |
| 4 | Timers / real-time | **Client timers + REST polling (10s)** |
| 5 | Reporting/export | **Excel + CSV + PDF** |
| 6 | Table source mode | **Dual-mode**: Local (Phase D) + API/POS WebSocket (future) |
| 7 | Bulk table management | **Option gamma**: CRUD + CSV/XLSX bulk import |
| 8 | Bulk management UI | **Manager-only `/admin/tables` page** |
| 9 | Audit log for table changes | **No** |
| 10 | Table deletion guard | **`?force=true` required** if status != available |
| 11 | API/POS sync direction | **Two-way sync via WebSocket** |

---

## 5. Architecture (summary)

- **Frontend**: React 18 (CRA) + Zustand + TanStack Query + Tailwind + shadcn/ui
- **Backend**: FastAPI (Python 3.11) + Motor (async Mongo)
- **Database**: MongoDB (collections: `tables`, `waiting_sessions`, `app_state`)
- **Real-time**: Client-side timers + 10s REST polling in v1
- **Auth**: Deferred (Option A no-auth / Option B JWT)
- **Dual-mode**: Provider/Strategy pattern with `table_source` config flag
  (`"local"` | `"api"`). Service layer and frontend are mode-agnostic.

Detailed architecture: `/app/docs/12-17, 21`

---

## 6. Prioritized backlog

### P0 — Must complete for functional product

- [x] Phase A — Project understanding & documentation
- [x] Phase B — Architecture setup (skeleton + deps)
- [x] Phase C — Database design & seed script
- [x] Dual-mode architecture documentation
- [ ] Phase D — Core table mutators API + Provider pattern
- [ ] Phase D' — Bulk table management (CRUD + CSV/XLSX)
- [ ] Phase E — React foundation: read-only grid

### P1 — After read-only grid achieves parity

- [ ] Phase F — Reservation & seating workflow UI
- [ ] Phase G — Timers & state sync
- [ ] Phase H — Search, filtering, categories

### P2 — Productionisation

- [ ] Phase I — Reports & export (XLSX, CSV, PDF)
- [ ] Phase J — Testing & validation (pytest + Playwright)
- [ ] Phase K — Deployment preparation

### Future — Post-v1

- Mode B: API/POS two-way WebSocket sync (`APIProvider` + POS adapter)
- Authentication (Option B JWT)
- Multi-tenant (`tenant_id` on every doc; per-tenant `app_state`)
- Soft-undo for "Reset all" (5-second toast)
- Capture waiting time when an occupied table is Cleared (fixes R-02)
- Configurable section ranges (move out of code into `app_state.sections`)
- User-defined categories (replaces VIP/Email/Complain enum)
- Real-time hostess hand-off (push notifications for shift change)

---

## 7. Acceptance criteria (migration as a whole)

A hostess running both the Flutter app and the React app **side by side**
should not be able to identify a difference in:

- Visible cards at any responsive size
- Workflow outcomes (every Reserve/Assign/Close/Clear behaves identically)
- Persisted state across restarts
- Report numbers (avg / max / min / counts)
- Excel output (column widths, gaps, orange cells, formatting)

Any deviation is a bug to be fixed before sign-off, or a deliberate delta
logged in `/app/docs/CHANGELOG.md`.

---

## 8. Risks (top 5)

Full register: `/app/docs/11_migration_risks.md`

1. **R-01** Waiting sessions split across two key prefixes (existing Flutter
   bug). Migration fixes by unifying into `waiting_sessions` with `type`.
2. **R-03** Multi-device race conditions (new in migration). Mitigated via
   optimistic concurrency control (`version` + `409`).
3. **R-06** Naive React port -> re-render storm. Mitigated by Zustand
   selectors + single `tick` slice.
4. **R-16** 800-line dialog widget. Mitigated by splitting into 6 leaf
   components.
5. **R-19** `_TableDialog` works on a **copy** of the table. React must
   open with a snapshot, not a live binding.
