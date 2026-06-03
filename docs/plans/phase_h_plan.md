# Phase H — Implementation Plan (Stage 4 artefact)

> **Status: LOCKED 2026-05-30.** Approval captured in CR-0014 from
> customer ("1. customer (owner) + E1 agent (implementer) / 2.5
> option a (Flutter parity, re-sort by status) / 3. approved").

## 1. Locked decisions

| # | Decision | Source |
|---|---|---|
| 1 | Search matches table id only (Flutter parity) | C-21 |
| 2 | `selectedMode` + `searchQuery` are client-only | C-22 |
| 3 | `Waiting` sort by raw `waiting_start_time` ASC (skew-immune) | C-23 |
| 4 | "All" mode re-sorts by status priority within section | C-24 (Stage 3 Q2.5 Option A) |
| 5 | AppBar: 1 row desktop / 2 rows tablet / 3 rows mobile. Reset + Report stay top-right always | Stage 3 Q2.4 |

## 2. Slices (sequential 1→4, slice 5 wraps up)

### Slice 1 — Store + filter selector + util
- **NEW** `frontend/src/utils/formatRoomId.js` — mirrors Flutter's
  `_formatRoomId`: digit-only inputs → `R#NNN` (zero-padded to 3); else
  upper-cased raw.
- **MOD** `frontend/src/store/useAppStore.js` — add fields `selectedMode`
  (default `null`), `searchQuery` (default `''`); add setters
  `setSelectedMode(mode)`, `setSearchQuery(q)`.
- **NEW** `frontend/src/hooks/useFilteredTables.js` — memoised selector:
  1. Apply mode predicate (`null`, `Not Arrived`, `Waiting`, `Seated`).
  2. Apply search predicate (formatted-id contains formatted-query
     OR raw-id contains raw-query; case-insensitive).
  3. Apply category predicate (OR semantics within `activeCategoryFilters`,
     gated on `breakfast_started`).
  4. Sort per C-23 / C-24 (and `Not Arrived`/`Seated`: numeric asc only).
  5. Returns `{ regular, dynamic, mode }`.

### Slice 2 — AppBar Mode tabs
- **NEW** `frontend/src/components/appbar/ModeTabs.jsx` — 4 pill
  buttons (All / Not Arrived / Waiting / Seated); reads + writes
  `selectedMode`.
- Responsive: horizontal scroll on mobile via `overflow-x-auto`.

### Slice 3 — AppBar Search field
- **NEW** `frontend/src/components/appbar/SearchField.jsx` — desktop:
  inline 240px input; mobile (<768): icon button that expands to
  fill-row input on tap, collapses on blur or `✕` click; reads + writes
  `searchQuery`.

### Slice 4 — AppBar Category filter chips
- **NEW** `frontend/src/components/appbar/CategoryFilterChips.jsx` —
  reads `app_state.active_category_filters` + `breakfast_started`;
  renders 3 toggle chips (VIP / Email / Complain); on click, posts to
  the EXISTING `useToggleCategoryFilter` hook (or creates one if absent)
  which mutates `app_state.active_category_filters` server-side via the
  app-state PATCH endpoint. Pre-breakfast: chips do not render.

### Slice 5 — Grid + AppBar wiring + AppBar responsive layout
- **MOD** `frontend/src/components/grid/TableGrid.jsx` — switch from
  raw `Object.values(tables)` to `useFilteredTables()`. Conditional
  layout: in `Waiting` mode render a single horizontal-scroll row with
  no sections, no dividers, no NR header, no "+ Add Extra Table". In
  other modes render existing sections + dynamic + Add Extra, but
  AddExtra visibility tightened to
  `breakfast_started && selectedMode === null` (per C-24 sibling rule).
- **MOD** `frontend/src/components/layout/AppBar.jsx` — 3-tier
  responsive layout via Tailwind `md:` / `xl:` breakpoints:
  - `<xl`: separate row for filter controls below brand row
  - `<md`: chips wrap to a 3rd row; search collapses to icon
  - all viewports: Reset + Report stay top-right in brand row
- **NEW** `tests/e2e/phase_h_filtering.spec.ts` — 9 test scenarios per
  doc 06 §9 (executed in Phase J — authored only this session).

## 3. Files inventory

| Path | Kind |
|---|---|
| `frontend/src/utils/formatRoomId.js` | NEW |
| `frontend/src/store/useAppStore.js` | MOD |
| `frontend/src/hooks/useFilteredTables.js` | NEW |
| `frontend/src/hooks/useTableMutations.js` | MOD (+toggleCategoryFilter mutation if not present) |
| `frontend/src/components/appbar/ModeTabs.jsx` | NEW |
| `frontend/src/components/appbar/SearchField.jsx` | NEW |
| `frontend/src/components/appbar/CategoryFilterChips.jsx` | NEW |
| `frontend/src/components/layout/AppBar.jsx` | MOD |
| `frontend/src/components/grid/TableGrid.jsx` | MOD |
| `tests/e2e/phase_h_filtering.spec.ts` | NEW (auth only) |
| `memory/CR_LEDGER.md` | MOD (CR-0014 row) |
| `memory/UNKNOWNS.md` | MOD (U-02 resolved; U-H-01..04 inline-resolved) |
| `docs/CHANGELOG.md` | MOD (Δ-13) |
| `docs/CONSTRAINTS.md` | MOD (C-21..C-24) |
| `memory/PRD.md` / `memory/AGENT_HANDOFF.md` / `README.md` / `docs/18_phased_migration_roadmap.md` | MOD (closure) |

## 4. QA bars
- ESLint clean on all changed frontend files.
- Backend untouched — no ruff / pytest run required.
- Playwright execution deferred to Phase J per standing owner directive.

## 5. Exit gate
- All 4 modes navigable; search works; chips filter; AddExtra hidden in
  non-null modes; Waiting mode shows horizontal scroll. Manual smoke
  validates 9 doc-06 §9 scenarios.
