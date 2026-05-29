# Agent Handoff — Operational Continuity

> Last updated: 2026-05-29 (Phase E implementation complete)

---

## Current Phase

**Phase E — Frontend Foundation**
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
| 2026-05-29 | E | Frontend foundation: read-only grid, 3 card types, category colors, responsive |

---

## Active Task

None. Phase E is complete. Phase F (Reservation & Seating UI) is next.

---

## Completed: Phase E Details

### API Layer
- `api/client.js` — Axios instance with REACT_APP_BACKEND_URL/api base
- `api/tables.js` — listTables(), getTable()
- `api/appState.js` — getAppState()

### Store + Hooks
- `store/useAppStore.js` — Zustand root store (tables map, appState)
- `hooks/useTables.js` — TanStack Query for GET /api/tables
- `hooks/useAppState.js` — TanStack Query for GET /api/app/state

### Components
- `layout/AppShell.jsx` — Outer wrapper (header + content)
- `layout/AppBar.jsx` — Top bar with logo + report icon
- `grid/TableGrid.jsx` — Section grouping + dividers + NR section
- `grid/SectionGrid.jsx` — Responsive CSS grid (useCols hook)
- `grid/DottedDivider.jsx` — Dashed line between sections
- `card/TableCard.jsx` — Status router + category color application
- `card/AvailableCard.jsx` — Code badge pill + "+" icon
- `card/ReservedCard.jsx` — Guest info + timer + "Waiting" bar (black)
- `card/OccupiedCard.jsx` — Guest info + elapsed + "Clear" bar (grey)
- `card/CategoryDots.jsx` — Vertical colored dots beside badge

### Utils
- `utils/categories.js` — getCardColors(), getCategoryDots(), priority logic
- `utils/sections.js` — bucketBySection(), section ranges
- `utils/time.js` — formatElapsedMin(), formatWaiting(), formatClockTime()
- `utils/responsive.js` — useCols(), useIsLandscape()

### Pages
- `pages/HomePage.jsx` — Main page with loading/error states

---

## Pending Work (Immediate)

### Phase F — Reservation & Seating Workflow (UI)
- `<TableDialog>` shell + 6 forms (Reserve/Assign/Close/Clear/Reassign/Reserve-from-Occupied)
- `<AddDynamicTableDialog>`
- Click handlers: pre-breakfast tap = toggle selection, post-breakfast tap = open dialog
- Inline "Clear" button on occupied cards (functional)
- `<CategoryMultiSelectPanel>` (pre-breakfast)
- Start/Reset buttons (functional)
- `<ResetButton>` confirmation dialog
- Optimistic-update mutations + 409 handling

### Phase G — Timers & State Sync
- `<TimerProvider>` with 1s setInterval
- Card-level timer display (waiting time, elapsed time)
- 10s REST polling (refetchInterval)

### Phase H — Search, Filtering, Categories
- Status mode tabs (Not Arrived / Waiting / Seated)
- Search field (expanding mobile, desktop)
- Category filter chips (OR logic)
- "Waiting" mode horizontal scroll layout

---

## Important Warnings

1. **`TableService` NEVER imports Motor** — talks to `TableProvider` only
2. `tables` uses `code` (not `id`) for human-facing label
3. Use `version` (optimistic CC) on every mutation
4. Waiting sessions are append-only and survive resets
5. Mode tab + search query are client-only state
6. `ensure_utc()` must be used when comparing Mongo datetimes with `now_utc()`
7. Categories bypass the provider (direct repo) — they're metadata, not state transitions
8. **Phase D' design boundary**: Admin CRUD/import creates permanent tables only. `is_dynamic` and `categories` are NOT part of admin payloads.
9. Dynamic table creation route is `POST /api/tables/dynamic` (not `POST /api/tables`)
10. **Card design**: Badge (#D0D0D0), "+" icon (#BDBDBD), all text (#424242), "Waiting" bar (#000), "Clear" bar (#888) NEVER change color with categories. Only card background and border change. Full spec: `/app/docs/22_card_design_spec.md`.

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
