# Agent Handoff — Operational Continuity

> Last updated: 2026-05-29 (Phase D implementation complete)

---

## Current Phase

**Phase D — Core Table Management API + Provider Pattern**
**Status**: COMPLETE

---

## Implementation Log

| Date | Phase | Delivered |
|------|-------|-----------|
| 2026-01 | A | 22 architecture & migration planning documents |
| 2026-01 | B | Backend + frontend skeletons, deps, Tailwind config, health endpoints |
| 2026-01 | C | Pydantic models, repositories, idempotent seed (177 tables), 18 passing tests |
| 2026-02 | Docs | Dual-mode architecture (doc 21), CHANGELOG deltas, roadmap update |
| 2026-05-29 | D | Provider layer, service layer, router layer (14 endpoints), all manually tested |

---

## Active Task

None. Phase D is complete. Phase D' is next.

---

## Completed: Phase D Details

### Provider Layer
- `providers/base.py` — `TableProvider` protocol with `required_status` support
- `providers/local_provider.py` — `LocalProvider` (MongoDB-direct, optimistic CC)

### Service Layer
- `services/tables_service.py` — 7 state-machine mutators + dynamic table add
- `services/app_state_service.py` — get, patch, start_breakfast, reset
- `services/categories_service.py` — bulk category add/remove

### Router Layer
- `routers/tables.py` — Table queries + mutators (9 endpoints)
- `routers/app_state.py` — App state (4 endpoints)
- `routers/categories.py` — Bulk categories (1 endpoint)

### Models Added
- `models/payloads.py` — Request/response DTOs (ReservePayload, AssignPayload, ClosePayload, etc.)

### Key Decisions Applied
- D1: Removed `ge=0` from guest fields (Flutter parity)
- D2: Reassign preserves `items` and `bill_amount`
- D3: Reassign preserves `comments` (not in payload)
- D4: Reserve-from-occupied preserves `comments`
- D5/D6: Reassign and reserve-from-occupied use `ReservePayload` (no comments)

### Fixes Applied
- `core/time.py`: Added `ensure_utc()` for MongoDB naive datetime handling
- Provider: Added `required_status` parameter for atomic state+version checking

---

## Pending Work (Immediate)

### Phase D' — Bulk Table Management
- CRUD endpoints on `/api/tables` for **permanent tables only**
  - `POST` (create): accepts `code`, `section`, `sort_order` only
  - `PUT` (update): accepts `section`, `sort_order` only
  - `DELETE`: with `?force=true` deletion guard
  - `is_dynamic` and `categories` are EXCLUDED from CRUD payloads
    (is_dynamic is operational — hostess creates dynamic tables during service;
    categories are per-session — hostess assigns before each breakfast)
- CSV/XLSX bulk import endpoint (columns: `code`, `section`, `sort_order`)
- Manager-only `/admin/tables` frontend page

### Phase E — Frontend Foundation
- Zustand store skeleton
- TanStack Query wiring
- Read-only table grid with sections

---

## Important Warnings

1. **`TableService` NEVER imports Motor** — talks to `TableProvider` only
2. `tables` uses `code` (not `id`) for human-facing label
3. Use `version` (optimistic CC) on every mutation
4. Waiting sessions are append-only and survive resets
5. Mode tab + search query are client-only state
6. `ensure_utc()` must be used when comparing Mongo datetimes with `now_utc()`
7. Categories bypass the provider (direct repo) — they're metadata, not state transitions
8. **Phase D' design boundary**: Admin CRUD/import creates permanent tables only (`is_dynamic=false`, `categories=[]`). `is_dynamic` and `categories` are NOT part of admin payloads. Dynamic tables = hostess operational flow (Phase D `POST /api/tables` with `name`). Categories = hostess pre-breakfast flow (Phase D `POST /api/tables/categories/bulk`).

---

## Files in Focus

| File | Status |
|------|--------|
| `backend/providers/base.py` | NEW (Phase D) |
| `backend/providers/local_provider.py` | NEW (Phase D) |
| `backend/services/tables_service.py` | NEW (Phase D) |
| `backend/services/app_state_service.py` | NEW (Phase D) |
| `backend/services/categories_service.py` | NEW (Phase D) |
| `backend/routers/tables.py` | NEW (Phase D) |
| `backend/routers/app_state.py` | NEW (Phase D) |
| `backend/routers/categories.py` | NEW (Phase D) |
| `backend/models/payloads.py` | NEW (Phase D) |
| `backend/core/time.py` | MODIFIED (added ensure_utc) |
| `backend/models/tables.py` | MODIFIED (removed ge=0) |
| `backend/models/waiting_sessions.py` | MODIFIED (removed ge=0) |
| `backend/server.py` | MODIFIED (registered new routers) |
