# Agent Handoff — Operational Continuity

> Last updated: 2026-05-29 (Phase D' implementation complete)

---

## Current Phase

**Phase D' — Bulk Table Management (CRUD + CSV/XLSX Import)**
**Status**: COMPLETE

---

## Implementation Log

| Date | Phase | Delivered |
|------|-------|-----------|
| 2026-01 | A | 22 architecture & migration planning documents |
| 2026-01 | B | Backend + frontend skeletons, deps, Tailwind config, health endpoints |
| 2026-01 | C | Pydantic models, repositories, idempotent seed (177 tables), 18 passing tests |
| 2026-02 | Docs | Dual-mode architecture (doc 21), CHANGELOG deltas, roadmap update |
| 2026-05-29 | D | Provider layer, service layer, router layer (14 endpoints) |
| 2026-05-29 | D' | Admin CRUD (create/update/delete) + CSV/XLSX bulk import (4 new endpoints) |

---

## Active Task

None. Phase D' is complete. Phase E (Frontend Foundation) is next.

---

## Completed: Phase D' Details

### New Endpoints
- `POST /api/tables` — Admin create permanent table (code, section, sort_order)
- `PUT /api/tables/{code}` — Update metadata (section, sort_order only)
- `DELETE /api/tables/{code}?force=true` — Delete with force guard
- `POST /api/tables/bulk-import` — CSV/XLSX upload (upsert by code)

### Design Boundary (key decision)
- `is_dynamic` and `categories` are **excluded** from all admin CRUD/import payloads
- Dynamic tables: created by hostess during service (`POST /api/tables/dynamic`)
- Categories: assigned by hostess before breakfast (`POST /api/tables/categories/bulk`)
- Admin CRUD always creates permanent tables (is_dynamic=false, categories=[])

### Route Change from Phase D
- Dynamic table creation moved from `POST /api/tables` to `POST /api/tables/dynamic`
- `POST /api/tables` now serves admin creation (requires `code` in payload)

### Files Created
- `services/bulk_import_service.py` — CSV/XLSX parsing + validation + upsert

### Files Modified
- `routers/tables.py` — Added PUT, DELETE, admin create, bulk import endpoints
- `services/tables_service.py` — Added `create_permanent()`, `update_table()`, `delete_table()` 
- `models/payloads.py` — Added `AdminTableCreatePayload`, `TableUpdatePayload`

### Docs Updated
- `docs/15_api_blueprint.md` §3.8-3.9 — Corrected CRUD/import payloads
- `docs/CHANGELOG.md` Δ-02 — Added design refinement note
- `docs/18_phased_migration_roadmap.md` Phase D' — Updated deliverables

---

## Pending Work (Immediate)

### Phase E — Frontend Foundation
- Zustand store skeleton
- TanStack Query wiring (`useTables`, `useAppState`)
- `<AppShell>`, `<AppBar>`, `<TableGrid>`, `<SectionGrid>`, `<DottedDivider>`, `<TableCard>` (read-only)
- Responsive helpers per docs/09
- Status-based card rendering matching Flutter exactly (see docs/22_card_design_spec.md):
  - Available: grey bg, code badge pill (#D0D0D0) + "+" icon circle (#BDBDBD)
  - Reserved: grey bg, guest info + timer + "Waiting" bar (black #000)
  - Occupied: grey bg, guest info + elapsed + "Clear" bar (grey #888)
- Category-aware card coloring:
  - VIP → green tint #C8E6C9 + green border #4CAF50 + green dot
  - Email → orange tint #FFE0B2 + orange border #FF9800 + orange dot
  - Complain → yellow tint #FFF9C4 + yellow border #FFEB3B + yellow dot
  - Priority: VIP > Email > Complain (highest wins bg/border)
  - Badge, "+", text, bars NEVER change with categories
- Category dots beside code badge (vertical stack, priority order)

### Phase F — Reservation & Seating Workflow (UI)
- `<TableDialog>` with 6 forms
- `<AddDynamicTableDialog>`
- Inline "Clear" button on occupied cards
- `<CategoryMultiSelectPanel>` (pre-breakfast)
- `<ResetButton>` confirmation

---

## Important Warnings

1. **`TableService` NEVER imports Motor** — talks to `TableProvider` only
2. `tables` uses `code` (not `id`) for human-facing label
3. Use `version` (optimistic CC) on every mutation
4. Waiting sessions are append-only and survive resets
5. Mode tab + search query are client-only state
6. `ensure_utc()` must be used when comparing Mongo datetimes with `now_utc()`
7. Categories bypass the provider (direct repo) — they're metadata, not state transitions
8. **Phase D' design boundary**: Admin CRUD/import creates permanent tables only. `is_dynamic` and `categories` are NOT part of admin payloads. Dynamic tables = hostess operational flow. Categories = hostess pre-breakfast flow.
9. Dynamic table creation route is `POST /api/tables/dynamic` (not `POST /api/tables`)
10. **Card design**: Badge (#D0D0D0), "+" icon (#BDBDBD), all text (#424242), "Waiting" bar (#000), "Clear" bar (#888) NEVER change color with categories. Only card background and border change. Full spec: `/app/docs/22_card_design_spec.md`.

---

## Files in Focus

| File | Status |
|------|--------|
| `backend/providers/base.py` | Phase D |
| `backend/providers/local_provider.py` | Phase D |
| `backend/services/tables_service.py` | Phase D + D' |
| `backend/services/app_state_service.py` | Phase D |
| `backend/services/categories_service.py` | Phase D |
| `backend/services/bulk_import_service.py` | **Phase D' (NEW)** |
| `backend/routers/tables.py` | Phase D + D' |
| `backend/routers/app_state.py` | Phase D |
| `backend/routers/categories.py` | Phase D |
| `backend/models/payloads.py` | Phase D + D' |
| `backend/core/time.py` | Phase D (ensure_utc) |
| `backend/server.py` | Phase D (registered routers) |

---

## API Endpoint Summary (18 total)

### Table Queries (2)
- `GET /api/tables` — List with filters
- `GET /api/tables/{code}` — Get single

### State Machine Mutators (7)
- `POST /api/tables/{code}/reserve`
- `POST /api/tables/{code}/assign`
- `POST /api/tables/{code}/close`
- `POST /api/tables/{code}/clear`
- `POST /api/tables/{code}/reassign`
- `POST /api/tables/{code}/reserve-from-occupied`
- `POST /api/tables/dynamic` — Hostess dynamic table creation

### Admin CRUD (3) — Phase D'
- `POST /api/tables` — Create permanent table
- `PUT /api/tables/{code}` — Update metadata
- `DELETE /api/tables/{code}` — Delete (with ?force guard)

### Bulk Import (1) — Phase D'
- `POST /api/tables/bulk-import` — CSV/XLSX upload

### Categories (1)
- `POST /api/tables/categories/bulk`

### App State (4)
- `GET /api/app/state`
- `PATCH /api/app/state`
- `POST /api/app/start-breakfast`
- `POST /api/app/reset`
