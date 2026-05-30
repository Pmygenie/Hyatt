# MyGenie Hostess — Product Requirements Document

> Living product baseline. Defines WHAT the product does and must do.

---

## 1. Origin

**Migration**: Flutter (local-only) → React + FastAPI + MongoDB (full-stack web)
**Golden rule**: No existing business functionality may be lost during migration.

**Source**: `https://github.com/Pmygenie/Hyatt.git` branch `NR_section`
**Target**: React 18 + FastAPI + MongoDB

---

## 2. User Personas

| Persona | Description |
|---------|-------------|
| **Hostess** | Front-of-house staff; runs breakfast service daily |
| **Restaurant Manager** | Oversees service, reviews reports, manages tables |

---

## 3. Core Requirements

1. Feature parity with Flutter v1.0.0+1
2. Three-state table lifecycle (Available / Reserved / Occupied) with exact transitions
3. Pre-breakfast category tagging (VIP / Email / Complain)
4. Filterable status tabs (Not Arrived / Waiting / Seated)
5. Search across table codes
6. Category filter chips with OR logic
7. Dynamic (NR) tables with auto-naming WC-<N+1>
8. Mandatory comment to Close reserved tables
9. Waiting time persistence for analytics
10. 5-section grid layout
11. Reports with date-range filter + Excel/CSV/PDF export
12. Responsive UI
13. All state persisted except search query and mode tab

---

## 4. Architecture

- **Frontend**: React 18 + Zustand + TanStack Query + Tailwind + shadcn/ui
- **Backend**: FastAPI + Motor (async Mongo)
- **Database**: MongoDB (tables, waiting_sessions, app_state)
- **Pattern**: Dual-mode provider (Local now, API/POS future)

---

## 5. What's Been Implemented

| Date | Phase | Delivered |
|------|-------|-----------|
| 2026-01 | A | 22 architecture & migration planning documents |
| 2026-01 | B | Backend + frontend skeletons, deps, health endpoints |
| 2026-01 | C | Pydantic models, repositories, idempotent seed (177 tables), 18 tests |
| 2026-02 | Docs | Dual-mode architecture, CHANGELOG, roadmap update |
| 2026-05-29 | D | Provider layer + Service layer + Router layer (14 endpoints) |
| 2026-05-29 | D' | CRUD (create/update/delete) + CSV/XLSX bulk import (4 new endpoints) |
| 2026-05-29 | E | Frontend foundation: read-only grid + card designs + category colors |
| 2026-05-29 | F | Reservation & seating workflow UI: 3 dialog variants + dynamic table creation + category multi-select + lifecycle controls |
| 2026-05-29 | Gov | **CR-0008/0009: introduced Stage 2 D&A; hardened 7-stage CR flow with mandatory owner approval gate (Q2a) and 4-bar QA rule (Q3a); retrofitted discovery docs for Phases A–F** |
| 2026-05-29 | F+ | **CR-0011: Phase F UI/UX polish (8 issues + 1 pre-existing bug); CR-0012: card sizing + 11px typography unification verified at 768/1280/1920** |

### Phase E Details:
- Zustand store + TanStack Query wiring (useTables, useAppState)
- API client layer (axios with REACT_APP_BACKEND_URL)
- AppShell + AppBar + TableGrid + SectionGrid + DottedDivider
- 3 card types: AvailableCard (badge + plus), ReservedCard (guest info + Waiting bar), OccupiedCard (guest info + Clear bar)
- Category-aware coloring: VIP=green, Email=orange, Complain=yellow with priority rule
- CategoryDots component (vertical dots beside code badge)
- Responsive grid: 2-14 columns based on viewport + orientation
- Card design spec documented in docs/22_card_design_spec.md

### Phase F Details:
- **TableDialog shell** + 3 status-specific forms (AvailableForm, ReservedForm, OccupiedForm)
  - Header: "Room Number" label + table `code` (top-left), close icon (top-right)
  - Body fields: Table Number, Adult, Children, (Comment when relevant), Location radio (Indoor/Outdoor)
  - Reserved/Occupied dialogs **pre-fill** with current reservation data (decision #2)
  - Reserve-from-Occupied behaves as **same-party edit** (decision #3)
  - Comment field is **single-line input** (decision #1)
- **Card click handlers**:
  - Pre-breakfast tap → toggle selection (blue `#2196F3` border overrides category border)
  - Post-breakfast tap → open status-aware TableDialog
  - Inline `Clear` button on OccupiedCard → direct clear mutation (no dialog)
- **CategoryMultiSelectPanel** (pre-breakfast):
  - Mounts when `selectedCodes.length > 0` AND `breakfast_started === false`
  - Tristate checkboxes for VIP/Email/Complain (checked iff every selected table has it; indeterminate otherwise)
  - Single bulk API call per toggle: `POST /api/tables/categories/bulk`
- **AddDynamicTableDialog** + "+ Add Extra Table" footer button
  - Visibility: breakfast started AND no filters active (Phase H filters not yet active)
  - Empty input → backend assigns `WC-{N+1}` (PRD #7)
  - Custom names supported (e.g., `Bar-1`, `Table Smith`)
- **Lifecycle controls** in AppBar:
  - `StartBreakfastButton` (yellow) → `POST /api/app/start-breakfast`
  - `ResetButton` (with AlertDialog confirm) → `POST /api/app/reset`; copy clarifies "Reports remain intact" (waiting_sessions preserved)
- **Optimistic mutations** with `If-Match: <version>` header (PRD §4 optimistic CC)
  - 409 Conflict → toast "Table state changed — refreshing" + invalidate `['tables']`
  - Sonner toast wired globally in `App.js`
- **Selection store** (`useSelectionStore`) — local-only client state, cleared on Start Breakfast and Reset
- Zero backend changes (all 14 endpoints from Phase D/D' consumed as-is)

---

## 6. Prioritized Backlog

### P0 — Must complete
- [x] Phase A — Project understanding
- [x] Phase B — Architecture setup
- [x] Phase C — Database design & seed
- [x] Phase D — Core table mutators API + Provider pattern
- [x] Phase D' — Bulk table management (CRUD + CSV/XLSX, permanent tables only)
- [x] Phase E — React foundation: read-only grid + card designs + category colors (spec: docs/22)

### P1 — After grid parity
- [x] Phase F — Reservation & seating workflow UI
- [x] Phase G — Timers & state sync (CR-0010 closed 2026-05-30; CR-0013 UTC-offset hotfix + CR-0013a cosmetic floor closed same day)
- [x] Phase H — Search, filtering, categories (CR-0014 closed 2026-05-30; CR-0014a 6-issue polish + CR-0014b 5-issue polish + **CR-0014c pre-breakfast filter row simplification** all closed 2026-05-30)
- [x] **Phase I — Reports & export** (CR-0015 closed 2026-05-30 — 2 tabs, 5-card Summary, 6-col Day Wise table with sticky Date column, XLSX/CSV/PDF exports, IST timezone boundaries)
- [ ] Phase J — Testing & validation

### P2 — Productionisation
- [ ] Phase I — Reports & export
- [ ] Phase J — Testing & validation
- [ ] Phase K — Deployment preparation

### Future
- Mode B: API/POS two-way WebSocket sync
- Authentication (JWT)
- Multi-tenant support

---

## 7. Next Tasks (Priority Order)

1. **Phase I — Reports & Export.** Open CR-0015. Spec at
   `/app/docs/08_reporting_export.md`. Endpoints `/api/reports/...`
   need to be added; frontend `<ReportPage>` with 2 tabs
   (Current Date / Day-Wise) + export buttons (xlsx/csv/pdf).
2. **Phase J — Testing & validation.** Execute the Playwright suites
   authored across phases G + H (`tests/e2e/phase_g_*.spec.ts`,
   `tests/e2e/phase_h_filtering.spec.ts`).
3. Deferred backlog (promote when scoped):
   - Server clock-skew compensation (`useServerClockSkew` hook) —
     proper fix for the symptom CR-0013a floors over.
   - `.env.example` committed (closes latent U-05).
NT_HANDOFF.md` §"Phase G — Awaiting Approval",
   capture approval verbatim into `CR_LEDGER.md`, then execute the 5 plan
   slices.
2. **Phase H** — Search, filtering, categories (mode tabs + search field + filter chips).
   Visibility branches in `AddExtraTableButton` are already prepared for filter state.
3. **Phase I** — Reports & export.
