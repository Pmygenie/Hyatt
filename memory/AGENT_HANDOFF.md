# Agent Handoff — Operational Continuity

> Last updated: 2026-05-29 (Phase F implementation complete)

---

## Current Phase

**Phase F — Reservation & Seating Workflow (UI)**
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
| 2026-05-29 | F | Reservation & seating UI: 3 dialog variants + dynamic table dialog + category multi-select + lifecycle controls + optimistic mutations |
| 2026-05-29 | F+ | CR-0011 UI/UX polish: 8 issues fixed (panel position, optimistic categories, dialog header, location row, card uniform layout, NR label, dividers, comment icon) + pre-existing Reserve/Reassign comment bug |
| 2026-05-29 | F+ | **CR-0012 card-layout & typography polish: replaced aspect-ratio sizing with `grid-auto-rows minmax(135px, auto)`; unified 11px text scale across all card elements; tightened NR label + divider margins; action bar height-locked; verified at 768/1280/1920 viewports** |

---

## Active Task

None. CR-0011 closed 2026-05-29. **Phase G (CR-0010) is unblocked** and
awaiting Stage 3 owner approval gate.

---

## Completed: Phase F Details

### Locked Design Decisions (this session)

| # | Decision |
|---|---|
| 1 | Close form comment → **single-line input** (`<Input>`) |
| 2 | Reserved/Occupied dialogs → **pre-fill with current reservation data** |
| 3 | Reserve-from-Occupied → **same-party edit** (pre-filled) |
| 4 | `location_type` → already in payload (Indoor/Outdoor enum) — no backend work |
| 5 | "Room Number" in dialog header → **table `code`** (e.g. `R#012`) — pure relabel |

### Mutation infrastructure
- `api/mutations.js` — Axios POST helpers for all 10 mutating endpoints (state machine + dynamic + category bulk + lifecycle). Sends `If-Match: <version>` header.
- `hooks/useTableMutations.js` — TanStack `useMutation` wrappers for each:
  - `useReserveTable` / `useAssignTable` / `useCloseTable` / `useClearTable`
  - `useReassignTable` / `useReserveFromOccupied`
  - `useCreateDynamicTable` / `useBulkUpdateCategories`
  - `useStartBreakfast` / `useResetApp`
  - **409 Conflict** → `toast.error("Table state changed — refreshing")` + invalidate `['tables']`
  - Other errors → `toast.error(error.detail || ...)`

### Dialog system (`components/dialog/`)
- `TableDialog.jsx` — shell + status router (Available/Reserved/Occupied)
  - Header: "ROOM NUMBER" label + `table.code`, close icon (×)
  - Backdrop / ESC / × all close; focus trap via Radix `Dialog`
- `DialogFieldGroup.jsx` — shared body (Table Number / Adult / Children / Comment / Location radio)
  - Helpers: `buildInitialValues(table)`, `buildPayload(values, opts)`
- `AvailableForm.jsx` — buttons: `Reserve` (yellow `#F5C518`) · `Assign` (green `#16A34A`)
- `ReservedForm.jsx` — buttons: `Assign` · `Close` (red `#DC2626`); inline error if comment empty
- `OccupiedForm.jsx` — buttons: `Reserve` · `Reassign` · `Clear` (grey `#888`)
- `AddDynamicTableDialog.jsx` — title "Extra Table Name" + divider + single input + `Cancel` / `Add` (orange `#F97316`)

### Card interaction (`components/card/TableCard.jsx`)
- Pre-breakfast tap → `useSelectionStore.toggle(code)` (blue border overrides category border)
- Post-breakfast tap → `setDialogOpen(true)` → mounts `<TableDialog>`
- Inline `Clear` bar on `OccupiedCard` → `useClearTable` direct mutation, `e.stopPropagation()` prevents dialog open

### Category management (`components/category/CategoryMultiSelectPanel.jsx`)
- Sticky panel between AppBar and grid, mounts when `selectedCodes.length > 0`
- Tristate checkboxes — per category:
  - `true` if every selected table has it
  - `false` if none have it
  - `"indeterminate"` otherwise
- Toggle → single `POST /api/tables/categories/bulk` with `{codes, category, add}`
- "Clear" link to deselect all
- Auto-hidden after `breakfast_started === true` (gated by HomePage)

### Lifecycle controls (`components/controls/LifecycleButtons.jsx`)
- `<StartBreakfastButton>` (yellow) → `POST /api/app/start-breakfast` + clears selection store
- `<ResetButton>` → opens Radix `<AlertDialog>` with confirm copy: *"All reservations and seated tables will be cleared. Dynamic tables will be removed. **Reports remain intact** — waiting sessions are preserved for analytics."* → `POST /api/app/reset`

### "Add Extra Table" button (`components/controls/AddExtraTableButton.jsx`)
- Full-width dashed-border card, radius 12px, `Plus` + label
- Mounts only when `breakfast_started === true` (filter visibility logic also defers to Phase H — currently treats filters as never-active)
- Placed at bottom of `<TableGrid>`, after the NR section

### Selection store (`store/useSelectionStore.js`)
- Zustand store with `selectedCodes: string[]`
- Actions: `toggle(code)`, `clear()`, `isSelected(code)`
- Cleared on `Start Breakfast` and `Reset`

### Wiring changes
- `App.js` → mounted `<Toaster richColors position="top-right" />` from `@/components/ui/sonner`
- `AppBar.jsx` → renders `StartBreakfastButton` or `ResetButton` based on `appState.breakfast_started`
- `TableGrid.jsx` → appends `<AddExtraTableButton>` after NR section
- `HomePage.jsx` → mounts `<CategoryMultiSelectPanel>` only when `!breakfast_started`
- `OccupiedCard.jsx` → accepts optional `onClearClick` prop on the Clear bar
- `TableCard.jsx` → became interactive button with click router

---

## Pending Work (Next phase)

### Phase G — Timers & State Sync
- `<TimerProvider>` with 1s setInterval (or `useEffect` interval) to drive card timers without re-fetching
- Card-level timer display refresh (waiting time on Reserved, elapsed time on Occupied)
- 10s REST polling via TanStack Query `refetchInterval`

### Phase H — Search, Filtering, Categories
- Status mode tabs (Not Arrived / Waiting / Seated)
- Search field (expanding mobile, inline desktop)
- Category filter chips (OR logic)
- "Waiting" mode horizontal scroll layout
- "+ Add Extra Table" visibility now reads filter state from these (today only checks `breakfast_started`)

---

## Important Warnings → moved to `/app/docs/CONSTRAINTS.md`

Runtime invariants previously listed inline here have graduated to the
canonical, append-only `CONSTRAINTS.md` register (entries C-01 through
C-14). The mapping is preserved for historical reference:

| Old warning # | New constraint ID | Topic |
|---|---|---|
| 1 | C-01 | TableService never imports Motor |
| 2 | C-04 | Use `code` not `id` for human labels |
| 3 | C-02, C-07 | Optimistic CC via version + If-Match |
| 4 | C-06 | waiting_sessions append-only across reset |
| 5 | C-13 | Mode tab + search are client-only |
| 6 | C-05 | ensure_utc() for datetime comparisons |
| 7 | C-12 | Categories bypass the provider |
| 8 | C-09 | Admin CRUD excludes is_dynamic / categories |
| 9 | C-08 | Dynamic creation route is /api/tables/dynamic |
| 10 | C-10 | Card chrome colours never change with category |
| 11 | C-02 | Frontend If-Match header on mutations |
| 12 | C-14 | Selection store is client-only |

**For the authoritative, current list, read `/app/docs/CONSTRAINTS.md`.**
This handoff doc no longer duplicates it.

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

---

## Phase F — Smoke Test Evidence

End-to-end Playwright smoke (run 2026-05-29):

| # | Scenario | Result |
|---|---|---|
| 1 | Pre-breakfast tap toggles selection on R#001/R#003/R#005 | ✅ blue borders + "3 selected" panel shown; no dialog opened |
| 2 | Tick VIP → bulk-apply | ✅ R#001 background becomes `rgb(200, 230, 201)` (VIP green) |
| 3 | Start Breakfast | ✅ panel hidden, Reset btn visible, Add Extra Table btn visible |
| 4 | Post-breakfast tap on R#002 opens dialog | ✅ TableDialog with Reserve + Assign |
| 5 | Reserve form submit (table=12, adult=2, children=1, indoor) | ✅ R#002 → reserved card with Waiting bar |
| 6 | "+ Add Extra Table" with empty input → WC-1 created | ✅ WC-1 card appears in NR section |
| 7 | Reset confirm | ✅ all tables back to available, Start Breakfast btn restored |

All scenarios passed in the preview environment.
