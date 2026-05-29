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
| 2026-05-29 | F | **Reservation & seating UI: 3 dialog variants + dynamic table dialog + category multi-select + lifecycle controls + optimistic mutations** |

---

## Active Task

None. Phase F is complete. Phase G (Timers & State Sync) is next.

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

## Important Warnings

1. **`TableService` NEVER imports Motor** — talks to `TableProvider` only
2. `tables` uses `code` (not `id`) for human-facing label
3. Use `version` (optimistic CC) on every mutation — sent as `If-Match` header from frontend
4. Waiting sessions are append-only and survive resets
5. Mode tab + search query are client-only state
6. `ensure_utc()` must be used when comparing Mongo datetimes with `now_utc()`
7. Categories bypass the provider (direct repo) — they're metadata, not state transitions
8. **Phase D' design boundary**: Admin CRUD/import creates permanent tables only. `is_dynamic` and `categories` are NOT part of admin payloads.
9. Dynamic table creation route is `POST /api/tables/dynamic` (not `POST /api/tables`)
10. **Card design**: Badge (#D0D0D0), "+" icon (#BDBDBD), all text (#424242), "Waiting" bar (#000), "Clear" bar (#888) NEVER change color with categories. Only card background and border change. Full spec: `/app/docs/22_card_design_spec.md`.
11. **Phase F**: Frontend mutations send `If-Match: <version>` for optimistic CC; 409 conflicts toast + invalidate `['tables']`. All UI is mode-agnostic (works against `LocalProvider` today, future `APIProvider` unchanged).
12. **Selection store** is client-only and is cleared on Start Breakfast + Reset. It is NOT the same as `app_state.selected_tables` on the backend (which is currently unused by Phase F UI).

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
