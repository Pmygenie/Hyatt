# Phase H — Search, Filtering & Categories — Discovery

> Status: **LOCKED 2026-05-30** — Stage 3 approval captured in CR-0014.

Source CR: **CR-0014** in `/app/memory/CR_LEDGER.md`.

## 1. Goal (one-liner)

Wire three independent client-side filter dimensions (status mode tab,
search query, category chips) into the existing read-only grid, plus
mode-specific layouts. The bulk-categories backend endpoint already
exists from Phase F — Phase H is **purely frontend**.

## 2. Facts (verified against doc 06 + current code)

1. Backend `POST /api/tables/categories/bulk` already implemented
   (`routers/categories.py` line 21-25). No backend work needed.
2. `app_state.active_category_filters` is already persisted and round-tripped
   (`models/app_state.py`). No new server field needed.
3. `selectedMode` and `searchQuery` are **client-only** per Flutter parity
   (doc 06 §2.5: "selectedMode is NOT persisted across app restarts").
4. Doc 06 §3 documents an id-only search (NOT tableNumber, NOT comments)
   despite the README hinting otherwise. We preserve the actual Flutter
   behaviour.
5. Doc 06 §5 sort rules in "All" mode: status priority (avail=0, reserved=1,
   occupied=2) THEN `extractNumber(id)` ascending. Section assignment by
   id range is unchanged.
6. Doc 06 §5.1 `Waiting` mode special: single horizontal scroll row, no
   sections; combines regular + dynamic tables.
7. Doc 06 §6 `+ Add Extra Table` button shows only when
   `breakfast_started && selectedMode === null`.
8. Doc 06 §6 `NR` header label shows only when `selectedMode === null`.
9. Existing `bucketBySection` util already does section assignment by
   `table.section` (Phase E). Sort logic to be added in `useFilteredTables`.
10. Current AppBar (`components/layout/AppBar.jsx`) has 2 clusters: brand
    left, Reset+Report right. Phase H adds 3 new clusters that must coexist
    responsively without losing Reset/Report visibility.

## 3. Resolved unknowns (this CR)

- **U-H-01** — "All" mode sort behaviour: keep tables in numeric position
  regardless of status, or re-sort by status priority?
  **Decision**: Option A (Flutter parity — re-sort by status, then numeric).
  Captured in `CR_LEDGER.md` CR-0014 approval comments.
- **U-H-02** — AppBar responsive layout when squeezed: drop something, or
  flow to multiple rows?
  **Decision**: 1 row desktop (≥1280), 2 rows tablet (768-1279), 3 rows
  mobile (<768). Reset + Report stay top-right on every viewport.
- **U-H-03** — `Waiting` mode sort uses computed elapsed seconds
  (client-clock) or raw timestamp ASC (server-clock)?
  **Decision**: raw `waiting_start_time` ASC (oldest = longest waiting,
  appears leftmost). Skew-immune. Re-uses CR-0013a lesson.
- **U-H-04** — `searchQuery` normalisation: should `formatRoomId` exist
  client-side or call a backend helper?
  **Decision**: Pure client-side helper `formatRoomId(s)` mirroring
  Flutter's `main.dart` regex. No round-trip.
- **U-02** (promoted from DEFERRED, resolved here) — `+ Add Extra Table`
  visibility under filter state: `breakfast_started && selectedMode === null`
  (per doc 06 §6).

## 4. Risks

- **R-H-01** — Search runs on every keystroke. At 177+ cards × 1s tick,
  naïve full-tree re-render could jank.
  **Mitigation**: `useFilteredTables` memoised on
  `[tables, selectedMode, searchQuery, activeCategoryFilters]` only;
  NOT on `tick`. Search results are time-invariant; only the displayed
  timer strings depend on tick (already handled per C-17).
- **R-H-02** — `Waiting` mode sort by computed elapsed = client-clock
  dependent. Same bug-shape as CR-0013/0013a.
  **Mitigation**: U-H-03 decision above — sort by raw timestamp ASC.
- **R-H-03** — Category chips clicked rapidly issue N optimistic
  bulk-updates that race.
  **Mitigation**: existing `useBulkUpdateCategories` in
  `useTableMutations.js` already handles atomic optimistic updates with
  snapshot rollback (CR-0011 Slice 6). No change required.
- **R-H-04** — Pre-existing `useSelectionStore` (Phase F bulk-categorise)
  vs new `activeCategoryFilters` (Phase H filter chips) may confuse
  hostesses if the two terms look similar in UI.
  **Mitigation**: keep "Select" semantics (pre-breakfast tap to tag) and
  "Filter" semantics (post-breakfast chip toggle) visually distinct —
  chips have a different background/border style than checked tristate
  checkboxes.

## 5. Proposed constraints

- **C-21** — Search matches table `code`/`id` only, never `table_number`
  or `comments` (Flutter parity, doc 06 §3.3).
- **C-22** — `selectedMode` + `searchQuery` are client-only state
  (Zustand, no persistence, no server round-trip). Reset to defaults on
  page reload.
- **C-23** — `Waiting`-mode sort uses raw `waiting_start_time` ASC,
  never `Date.now() - waiting_start_time`. Server-clock-only, skew-immune.
- **C-24** — In "All" mode within each section, sort by
  `(statusPriority, extractNumber(code))` where status priority is
  `available=0 < reserved=1 < occupied=2`. Locked from Stage 3 Q2.5
  Option A.
