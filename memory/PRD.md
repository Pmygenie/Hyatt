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
| **2026-06-02** | **J** | **Phase J — Testing & Validation: COMPLETE (190 tests, all green)** |

### Phase J (Testing & Validation) — Delivered 2026-06-02

**190 automated tests across 3 suites — ALL GREEN:**

| Suite | Tool | Tests | Status |
|-------|------|-------|--------|
| Backend pytest | pytest + pytest-asyncio | 92 | ALL PASS |
| Frontend Vitest | Vitest 4.x | 88 | ALL PASS |
| Playwright E2E | Testing agent | 10 journeys | ALL PASS |
| **TOTAL** | | **190** | **ALL GREEN** |

**Backend (92 tests, 10 files):**
- State machine: 24 (7 happy-path + 11 wrong-state 409 + OCC + datetime)
- Reports + exports: 13
- App state: 8, Admin CRUD: 8, Queries: 8
- Dynamic tables: 6, Categories: 4, Architecture (C-01): 3
- Existing Phase C: 18 (repositories + seed)

**Frontend Vitest (88 tests, 9 files):**
- formatRoomId: 13, time.js: 13, fmtTime: 10, categories: 9
- sections: 4, responsive: 12, filtering: 11
- useAppStore: 10, useSelectionStore: 5

**Playwright E2E (10 journeys):**
- Startup, pre-breakfast tagging, start breakfast, reserve+assign
- Close (comment required), clear occupied, dynamic tables
- Reset, search, reports page

**Deliverables:**
- `docs/CI.md` — CI guide with runner configs, coverage thresholds, pipeline stages
- `docs/PHASE_J_TEST_INVENTORY.md` — complete test inventory & coverage matrix

---

## 6. Prioritized Backlog

### P0 — Complete
- [x] Phase A through I — All complete
- [x] Phase J — Testing & Validation COMPLETE (190 tests, all green)
- [x] CR-0029 — Strip unused packages from requirements.txt (127→35 lines)

### P1 — Next
- [ ] Phase K — Deployment preparation

### P2 — Deferred
- Server clock-skew compensation (`useServerClockSkew` hook)
- `.env.example` committed
- 14-item UAT manual checklist (doc 19 §8) — owner walkthrough

---

## 7. Next Tasks (Priority Order)

1. **Phase K — Deployment Preparation**: Production .env.example, Mongo backup/restore drill, smoke-test playbook, rollback plan
2. **UAT Manual Checklist**: 14-item walkthrough with hostess team (doc 19 §8)
3. **Owner sign-off**: Final acceptance per Q6 governance
