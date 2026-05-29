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
| 2026-05-29 | E | **Frontend foundation: read-only grid + card designs + category colors** |

### Phase E Details:
- Zustand store + TanStack Query wiring (useTables, useAppState)
- API client layer (axios with REACT_APP_BACKEND_URL)
- AppShell + AppBar + TableGrid + SectionGrid + DottedDivider
- 3 card types: AvailableCard (badge + plus), ReservedCard (guest info + Waiting bar), OccupiedCard (guest info + Clear bar)
- Category-aware coloring: VIP=green, Email=orange, Complain=yellow with priority rule
- CategoryDots component (vertical dots beside code badge)
- Responsive grid: 2-14 columns based on viewport + orientation
- Card design spec documented in docs/22_card_design_spec.md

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
- [ ] Phase F — Reservation & seating workflow UI
- [ ] Phase G — Timers & state sync
- [ ] Phase H — Search, filtering, categories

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

1. **Phase F**: Reservation & seating dialogs (TableDialog + 6 forms + AddDynamicTableDialog)
2. **Phase G**: Timers & state sync (1s client tick + 10s REST polling)
3. **Phase H**: Search, filtering, categories (mode tabs + search field + filter chips)
