# MyGenie Hostess — Product Requirements Document

> Living product baseline. Defines WHAT the product does and must do.

---

## 1. Origin

**Migration**: Flutter (local-only) -> React + FastAPI + MongoDB (full-stack web)
**Golden rule**: No existing business functionality may be lost during migration.

**Source**: `https://github.com/Pmygenie/Hyatt.git` branch `Emergent_01_06_26_16_53`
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
| 2026-05-30 | G | Timers & state sync (CR-0010 through CR-0013a) |
| 2026-05-30 | H | Search, filtering, categories (CR-0014 through CR-0014c) |
| 2026-05-30 | I | Reports & Export (CR-0015 through CR-0015a) |
| 2026-06-01 | post-I | Brand assets, env bootstrap, UI polish, timer fix, report fixes (CR-0016 through CR-0028) |
| **2026-06-02** | **J (partial)** | **Backend test suite: 92 tests across 10 test files — ALL PASSING** |

### Phase J (Testing & Validation) — Backend Tests Delivered (2026-06-02)

**92 backend tests across 10 files — ALL GREEN:**

| Test File | Tests | Status |
|-----------|-------|--------|
| test_state_machine.py | 24 (7 happy-path + 11 wrong-state 409 + 3 OCC + 2 datetime + 1 validation) | PASS |
| test_reports.py | 13 (aggregation + type filter + exports) | PASS |
| test_app_state.py | 8 (get/patch/start-breakfast/reset) | PASS |
| test_admin_crud.py | 8 (create/update/delete/force-delete) | PASS |
| test_queries.py | 8 (list/filter/search/get/healthz) | PASS |
| test_dynamic_tables.py | 6 (auto-name/custom/duplicate/clear-delete/close-delete/reset) | PASS |
| test_categories.py | 4 (add/idempotent/remove/multiple) | PASS |
| test_architecture.py | 3 (C-01 Motor import prohibition) | PASS |
| test_repositories.py | 10 (Phase C — existing) | PASS |
| test_seed.py | 8 (Phase C — existing) | PASS |

---

## 6. Prioritized Backlog

### P0 — Complete
- [x] Phase A through I — All complete
- [x] Phase J Backend — 92 tests, all passing

### P1 — Next (Phase J continued)
- [ ] Frontend unit tests (Vitest) — ~91 tests for utils, hooks, stores
- [ ] Playwright E2E — 12 new journeys + execute 4 existing specs
- [ ] CI.md documentation

### P2 — Productionisation
- [ ] Phase K — Deployment preparation

### Deferred
- Strip unused LLM deps from requirements.txt
- Server clock-skew compensation (`useServerClockSkew` hook)
- `.env.example` committed

---

## 7. Next Tasks (Priority Order)

1. **Phase J Frontend Unit Tests**: Set up Vitest, write ~91 tests for formatRoomId, time, fmtTime, categories, sections, responsive, filtering, stores
2. **Phase J Playwright E2E**: Execute 4 existing specs (Phases G+H) + write 12 new journey specs
3. **CI.md**: Document test runner configs, env requirements, coverage targets
4. Phase K — Deployment preparation
