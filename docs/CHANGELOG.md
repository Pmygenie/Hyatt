# Changelog (deliberate Δ vs. Flutter parity)

> This file logs every **deliberate** behavioural change the React +
> FastAPI + MongoDB migration introduces relative to the Flutter v1.0.0+1
> reference. **Empty Δ list at Phase 1 — no behavioural changes proposed
> here.**

The migration's golden rule is **no business logic change without
explicit approval**. Anything that lands in the list below has been
explicitly approved by the customer.

## Format

Each entry includes:
- **ID** (sequential)
- **Title**
- **Reason / customer approval**
- **Flutter behaviour** (was)
- **Migration behaviour** (is)
- **Risk register link**

## Δ Entries (in chronological order)

### Δ-01 — Dual-mode architecture (Local + API/POS)

- **Reason / customer approval**: Customer requires future POS integration
  via two-way WebSocket sync. Architecture must support both local
  (direct table management) and API-driven modes via a configuration flag.
  Approved 2026-02.
- **Flutter behaviour**: Tables are hardcoded locally; no external data source.
- **Migration behaviour**: Provider/Strategy pattern with two implementations:
  `LocalProvider` (Phase D, now) and `APIProvider` (future). A `table_source`
  config flag (`"local"` | `"api"`) selects the active provider. The service
  layer and frontend are mode-agnostic.
- **Risk register link**: N/A (new capability, not a parity break).
- **Full spec**: `/app/docs/21_dual_mode_architecture.md`

### Δ-02 — Phase D' Bulk Table Management (CRUD + CSV/XLSX)

- **Reason / customer approval**: Customer chose Option γ (CRUD + bulk
  CSV/XLSX import). Approved 2026-02. Design refined 2026-05.
- **Flutter behaviour**: Tables are hardcoded in `main.dart` (lines 107-294).
  No runtime CRUD for regular tables.
- **Migration behaviour**: Full CRUD on `/api/tables` + CSV/XLSX bulk import.
  Manager-only `/admin/tables` frontend page. Deletion requires `?force=true`
  if table status is not `available`. No audit log.
  **Design refinement (2026-05)**: `is_dynamic` and `categories` are excluded
  from the CRUD/import payloads. Rationale: admin CRUD creates permanent
  tables only (`is_dynamic` is always `false`); dynamic tables are an
  operational concept (hostess creates them during service via the "+ Add
  Extra Table" flow). Categories are per-session data (hostess assigns
  before each breakfast, cleared on reset); they don't belong in a
  floor-plan import. Both fields retain their existing write paths
  (Phase D's `POST /api/tables` for dynamic creation, Phase D's
  `POST /api/tables/categories/bulk` for category tagging).
- **Risk register link**: N/A (new capability).

### Δ-03 — Documentation hierarchy standardization

- **Reason / customer approval**: Customer requested standardized documentation
  ecosystem for multi-agent development. Approved 2026-02.

# Changelog (deliberate Δ vs. Flutter parity)

> This file logs every **deliberate** behavioural change the React +
> FastAPI + MongoDB migration introduces relative to the Flutter v1.0.0+1
> reference. **Empty Δ list at Phase 1 — no behavioural changes proposed
> here.**

The migration's golden rule is **no business logic change without
explicit approval**. Anything that lands in the list below has been
explicitly approved by the customer.

## Format

Each entry includes:
- **ID** (sequential)
- **Title**
- **Reason / customer approval**
- **Flutter behaviour** (was)
- **Migration behaviour** (is)
- **Risk register link**

## Δ Entries (in chronological order)

### Δ-26 — Hide selected-count + Clear link on mobile in CategoryMultiSelectPanel (CR-0028)

- **Reason / customer approval**: CR-0028 (Stage 3 verbatim 2026-06-01 — owner-authored Q6-compliant CR with every requirement explicit and mandatory: breakpoint `sm` (640 px), centre the category controls on mobile, keep `gap-5`, completely hide "X selected" counter on mobile, completely hide Clear action on mobile, scope limited to `CategoryMultiSelectPanel.jsx` only). Owner explicitly forbade any alternative Clear mechanism on mobile: *"Do not add any alternative Clear mechanism, badges, icons, long-press actions, or additional UI surfaces."*
- **Trigger**: owner uploaded two mobile screenshots showing the pre-breakfast category panel row clipping the third checkbox ("Complain") off the right edge at viewport ≈ 390 px. Root cause: the row used `flex justify-between gap-4` with the left cluster (`{count} selected` + `Clear` link) and the right cluster (3 tristate checkboxes with `gap-5`) totalling more horizontal width than fits in a mobile content area.
- **Surfaces shipped** (all *Mandatory under CR-0028*):
  - `frontend/src/components/category/CategoryMultiSelectPanel.jsx:67` — row `className` changed from `flex items-center justify-between gap-4` to `flex items-center justify-center sm:justify-between gap-4`. Below the `sm` (640 px) breakpoint the row centres its remaining child; at `≥ sm` it reverts to today's split layout.
  - `frontend/src/components/category/CategoryMultiSelectPanel.jsx:68` — left cluster `<div>` (containing the `{selectedTables.length} selected` span and the `category-panel-clear` button) `className` changed from `flex items-center gap-2` to `hidden sm:flex items-center gap-2`. Cluster is `display: none` below `sm` and reveals as a flex row at `≥ sm`.
- **Surfaces deliberately preserved**:
  - `gap-5` between the three checkboxes (clause 3 of Stage 3 approval).
  - All component logic: `useSelectionStore.selectedCodes` / `.clear`, `useBulkUpdateCategories`, `computeTriState`, the tristate `Checkbox` click handler, the `selectedTables.length === 0` guard, the bulk `POST /api/tables/categories/bulk` call.
  - All test ids: `category-panel`, `category-panel-clear`, `category-checkbox-${cat}`.
  - Desktop / tablet appearance (`≥ 640 px`) pixel-identical to today.
  - `CategoryFilterChips.jsx` (post-breakfast filter chips, different code path) — **NOT touched** per Stage 3 clause 6.
  - No backend / contract / mutation / data change.
- **Constraints introduced**: none.
- **UX note**: on mobile, "Clear all selected tables" is no longer reachable as a single tap. The other selection-management paths remain available — tap a selected card again to individually deselect, or tap **Start Breakfast** (which clears selection state). Per owner's explicit Stage 3 direction, no alternative mobile Clear surface was added.
- **Files changed**: `frontend/src/components/category/CategoryMultiSelectPanel.jsx`. **Single file, 2 className edits.** Backend untouched. All other frontend files untouched.

### Δ-25 — AddDynamicTableDialog mobile parity with CR-0026 (CR-0027)

- **Reason / customer approval**: CR-0027 (Stage 3 verbatim 2026-06-01 — owner authored a Q6-compliant CR with every clause explicit and mandatory: 16 px gutter on mobile, identical class set as CR-0026 (`w-[calc(100%-2rem)] max-w-[440px] max-h-[calc(100vh-2rem)] overflow-y-auto rounded-lg`), preserve title + input + Cancel/Add buttons + validation + API + test IDs, desktop / tablet unchanged, no internal-spacing / typography / input-height / button-size / structural changes, no backend change). Surfaced as a flagged follow-up at CR-0026 Stage 6.
- **Surfaces shipped** (all *Mandatory under CR-0027*):
  - `frontend/src/components/dialog/AddDynamicTableDialog.jsx:42` — `DialogContent` className replaced from `max-w-[420px] p-0 gap-0 [&>button]:hidden` to `w-[calc(100%-2rem)] max-w-[440px] max-h-[calc(100vh-2rem)] overflow-y-auto rounded-lg p-0 gap-0 [&>button]:hidden`. Width cap nudged 420 → 440 to match the other two dialogs (CR-0027 requirement #2 explicitly named `max-w-[440px]`).
- **Surfaces deliberately preserved** (per owner "Do not modify" list):
  - Test id `add-dynamic-dialog`, title `"Extra Table Name"`, the comments-style `<Input>`, the Cancel + Add buttons + their `handleCancel` / `handleAdd` handlers + the Enter-key wiring on the input — **untouched**.
  - Internal padding (`px-5 pt-4 pb-3` header, body padding, button row), typography (`text-lg font-semibold`), input height, button sizes / alignment, dialog content structure — **untouched**.
  - Desktop / tablet appearance — **untouched** (gutter only kicks in below 472 px viewport, identical math to CR-0026).
  - Backend, API, validation, mutation — **untouched**.
- **Result**: all three dialogs in the app (`TableDialog`, `ConfirmResetDialog` / `AlertDialogContent` in `LifecycleButtons`, `AddDynamicTableDialog`) now share the same outer mobile presentation. CR-0026's out-of-scope finding is closed.
- **Constraints introduced**: none.
- **Files changed**: `frontend/src/components/dialog/AddDynamicTableDialog.jsx`. **Single line, single file.** Backend untouched. All other frontend files untouched.

### Δ-24 — Mobile dialog outer-presentation tightening (CR-0026)

- **Reason / customer approval**: CR-0026 (Stage 3 verbatim 2026-06-01 — *"go"* on the Stage 4 plan with the 6 sub-decisions locked in: gutter 16 px, `rounded-lg` at all sizes, include max-height + `overflow-y-auto` safety, apply same treatment to `ConfirmResetDialog`, no internal spacing / typography / button / field-layout changes, no safe-area handling). Owner explicitly bounded scope: *"Do not modify: field layout, button alignment, input heights, font sizes, desktop appearance, other screen size appearance, backend logic."*
- **Surfaces shipped** (all *Mandatory under CR-0026*):
  - `frontend/src/components/dialog/TableDialog.jsx:37` — `DialogContent` className gained `w-[calc(100%-2rem)] max-h-[calc(100vh-2rem)] overflow-y-auto rounded-lg`. `max-w-[440px] p-0 gap-0 [&>button]:hidden` preserved.
  - `frontend/src/components/controls/LifecycleButtons.jsx:75` — `AlertDialogContent` (the Reset confirmation dialog) gained `w-[calc(100%-2rem)] max-w-[440px] max-h-[calc(100vh-2rem)] overflow-y-auto rounded-lg` className.
- **Layout math**:
  - At viewport `< 472 px`: dialog renders at `viewport − 32 px` width with 16 px gutter each side and 16 px gutter top + bottom budget reserved for vertical overflow.
  - At viewport `≥ 472 px`: dialog capped at `max-w-[440px]` and continues to centre — visual appearance pixel-identical to today.
  - `rounded-lg` (`0.5rem`) applies at every viewport (overrides shadcn's `sm:rounded-lg` default, which would have left square corners below the `sm` breakpoint).
- **Surfaces deliberately preserved** (per owner "Do not modify" list):
  - All three `TableDialog` variants' field layout, button alignment, input heights, font sizes, header padding, body padding (`px-5 py-4 space-y-4`), label sizes, radio layout — **untouched**.
  - Desktop / tablet appearance — **untouched** (gutter only kicks in below 472 px viewport because `max-w-[440px]` caps width, leaving `w-[calc(100%-2rem)]` as a no-op at wider viewports).
  - Animation, backdrop, test ids, mutations, contracts — **untouched**.
  - No safe-area-inset handling (flat 16 px on every device including notched ones, per Stage-3 sub-decision 6).
- **Out-of-scope finding flagged at Stage 6**: a third `DialogContent` instance exists in `frontend/src/components/dialog/AddDynamicTableDialog.jsx:40`. It was NOT in the Stage 3 approval scope (owner approval named only `ConfirmResetDialog` for parity), so per Q6 authoring rule 7 it was left untouched. Surfaced to owner for a future CR if visual parity across all three dialogs is desired.
- **Constraints introduced**: none.
- **Risk register link**: N/A.
- **Files changed**: `frontend/src/components/dialog/TableDialog.jsx`, `frontend/src/components/controls/LifecycleButtons.jsx`. **Backend untouched. All other frontend files untouched.**

### Δ-23 — Lock comment field in Occupied dialog + make card-level Clear bar passive (CR-0025)

- **Reason / customer approval**: CR-0025 (Stage 3 verbatim 2026-06-01 — *"Approved - go ahead"* on the bundle: A1+A2+A3+A4 for the comment lock, B1+B2+B3+B4 for the passive Clear bar). CR was authored Q6-compliant with zero optional sub-clauses.
- **Surfaces shipped** (all *Mandatory under CR-0025*):
  - `frontend/src/components/dialog/DialogFieldGroup.jsx` — new `commentReadOnly` prop (defaults to `false`) propagated to the comment `<Input>` as the `readOnly` HTML attribute.
  - `frontend/src/components/dialog/OccupiedForm.jsx` — passes `commentReadOnly` to `DialogFieldGroup`. `AvailableForm` and `ReservedForm` deliberately do NOT pass it, so their comment fields stay editable (scope-limited per A1).
  - `frontend/src/components/card/OccupiedCard.jsx` — grey "Clear" bar still rendered with the same color (`#888888`), label, geometry, and `clear-bar-${code}` test id (B1 + B2 preserved). Removed: `onClick`, `onKeyDown`, `role="button"`, `tabIndex`, `cursor-pointer`, `hover:opacity-90`. Dropped `onClearClick` prop from the component signature (B3).
  - `frontend/src/components/card/TableCard.jsx` — removed `useClearTable` import, removed `clearMutation` instantiation, removed `handleClearInline` handler, removed the `onClearClick` prop pass to `OccupiedCard`. Card-tap behaviour (`handleCardClick`) unchanged — still toggles selection pre-breakfast / opens the dialog post-breakfast (B3).
- **Surfaces deliberately preserved**:
  - `OccupiedForm.jsx` Reserve / Reassign payloads continue to call `buildPayload(values, { includeComments: true })`. Because the comment input is now read-only, `values.comments` cannot have been edited and equals `table.comments` — so the existing comment value is preserved on the wire (A3 — automatic, no special handling).
  - Dialog Clear button (`dlg-btn-clear` inside `OccupiedForm.jsx:80-88`) unchanged — same `POST /api/tables/{code}/clear`, same no-waiting-session contract. Risk **R-02** stays open and is **not** addressed by this CR (B4 + explicit owner direction: *"Keep the existing Clear-session behavior unchanged for now (do not address R-02 in this CR)"*).
  - No backend / contract / data change (A4).
- **Constraints introduced**: none.
- **Risk register link**: R-02 untouched. No regression to any other risk.
- **Files changed**: `frontend/src/components/dialog/DialogFieldGroup.jsx`, `frontend/src/components/dialog/OccupiedForm.jsx`, `frontend/src/components/card/OccupiedCard.jsx`, `frontend/src/components/card/TableCard.jsx`. **Backend untouched.**

### Δ-22 — Rollback of CR-0021 optional toggle (CR-0024 Option A)

- **Reason / customer approval**: CR-0024 (Stage 3 verbatim 2026-06-01 — *"option A approved"*). Per the Q6 governance rule installed in CR-0023, the "Include occupied durations" toggle that shipped under CR-0021 (Δ-20) was an *optional* sub-clause of Option A and therefore required its own verbatim sign-off. It did not have one. CR-0024 Option A is the strict revert.
- **Surfaces removed (all Mandatory under CR-0024 Option A — no optional sub-decisions)**:
  - `frontend/src/pages/ReportPage.jsx` — removed `include_occupied` URL search param parsing, the iOS-style pill toggle row, the `toggleIncludeOccupied` handler, and all references to `typeFilter`.
  - `frontend/src/hooks/useReport.js` — reverted `type` segment from the `["report", tab, from, to]` query key; reverted the 4th `type` argument from the hook signature and the fetcher call sites.
  - `frontend/src/api/reports.js` — reverted the `type` parameter from `fetchCurrentDate`, `fetchDayWise`, and `exportUrl`. Backend continues to apply its default `type="waiting"` filter on every request.
  - `frontend/src/components/report/DateRangeCard.jsx` — reverted the `typeFilter` prop (no longer accepts or forwards it).
  - `frontend/src/components/report/DownloadMenu.jsx` — reverted the `typeFilter` prop; export URLs no longer carry an explicit `type` query string.
- **Surfaces preserved (Mandatory under CR-0021 — out of scope for CR-0024)**:
  - Backend `type: "waiting" | "occupied" | "all"` query param on `/api/reports/{current-date,day-wise}{,/export}` with default `"waiting"`. Mongo `$or` predicate that treats `type`-missing legacy documents as `"waiting"`.
  - `ReportsService.current_date_report` / `day_wise_report` `type_filter` parameter and the `_type_query()` helper.
  - Δ-21 (`["report"]` cache invalidation in `useTableMutations.js`) — unrelated, stays.
- **Constraints introduced**: none.
- **Risk register link**: re-opens the visual concern flagged at the Δ-14 §11 → CR-0021 transition (occupied-duration data is now stored but unreachable through any UI surface). Owner accepted this trade-off explicitly. The data is preserved in Mongo and could be exposed in a future CR via a properly-approved surface.
- **Files changed**: `frontend/src/pages/ReportPage.jsx`, `frontend/src/hooks/useReport.js`, `frontend/src/api/reports.js`, `frontend/src/components/report/DateRangeCard.jsx`, `frontend/src/components/report/DownloadMenu.jsx`. **No backend changes.**

### Δ-20 — Waiting-session report `type` filter + UI toggle (CR-0021)

- **Reason / customer approval**: CR-0021 (Stage 3 verbatim 2026-06-01 — *"CR-0021 (option A) and CR-0022 (Approved) -- go ahead and update the docs as well"*). Owner reported that Reassign / Reserve-from-Occupied flows were inflating the per-room "waiting sessions" count in `/reports` because both `type="waiting"` (customer wait) and `type="occupied"` (previous-customer dwell) sessions were aggregated together. Δ-14 §11 had locked the merged behaviour; Δ-20 reverses §11 with a filter at the report layer instead of dropping the data, preserving Flutter parity at the storage layer.
- **Flutter behaviour**: Flutter rendered two separate widgets — `WaitingTimeReport` (reading SP key `waiting_time_<code>`) and `OccupiedTimeReport` (reading SP key `waitingtime_<code>`). The two streams never visually mixed.
- **Migration behaviour**: Mongo continues to store both kinds in `waiting_sessions` under the unified `type` discriminator (per `docs/14_mongodb_schema.md` lines 227-228, 239-241). The report layer now filters by `type`:
  - Backend: `GET /api/reports/{current-date,day-wise}{,/export}` accept `type: "waiting" | "occupied" | "all"` (default `"waiting"`). The Mongo predicate is `{$or: [{type: "waiting"}, {type: {$exists: false}}]}` when `type=waiting` so legacy documents predating the field are treated as customer-waits.
  - Frontend: new URL param `include_occupied` (default off → `type=waiting`, `=1` → `type=all`). A pill toggle ("Include occupied durations") appears directly under the date-range card on `/reports`. URL is the source of truth so the toggled view is shareable. `useReport` query key now includes `type` so React Query refetches on toggle. `exportUrl` + `DownloadMenu` thread `typeFilter` so downloads match the on-screen view.
- **Constraints introduced**: none — this Δ amends Δ-14 §11.
- **Risk register link**: closes R-01 *visually* (occupied durations no longer hidden — they are one click away via the toggle) while reversing the Δ-14 §11 default that mixed both into a single number.
- **Files changed**:
  - `backend/services/reports_service.py` — `current_date_report` + `day_wise_report` accept `type_filter` parameter; module-level `_type_query()` helper.
  - `backend/routers/reports.py` — `type` Query param added to all 4 endpoints (JSON + export, both tabs).
  - `frontend/src/api/reports.js` — `fetchCurrentDate`, `fetchDayWise`, `exportUrl` accept `type`.
  - `frontend/src/hooks/useReport.js` — `type` threaded through queryKey + fetcher args.
  - `frontend/src/pages/ReportPage.jsx` — read `include_occupied` URL param; render toggle; pass `typeFilter` to `useReport` + `DateRangeCard`.
  - `frontend/src/components/report/DateRangeCard.jsx` — forward `typeFilter` to `DownloadMenu` (both desktop + mobile rows).
  - `frontend/src/components/report/DownloadMenu.jsx` — accept `typeFilter` and forward to `exportUrl`.

### Δ-21 — Report query cache invalidation on session-writing mutations (CR-0022)

- **Reason / customer approval**: CR-0022 (Stage 3 verbatim 2026-06-01 — *"CR-0021 (option A) and CR-0022 (Approved) -- go ahead and update the docs as well"*). Owner reported that the report screen showed a stale session count after Reserve→Assign until manual navigation-away/refresh.
- **Flutter behaviour**: Flutter persisted to local `SharedPreferences` and re-read on every screen open — there was no client cache layer.
- **Migration behaviour**: The React frontend caches both `["tables"]` and `["report", tab, from, to, type]` via TanStack Query with a 30s stale time. Prior to Δ-21, `invalidateAll()` (in `frontend/src/hooks/useTableMutations.js`) only invalidated `["tables"]`. After any session-writing mutation (`useAssignTable`, `useReassignTable`, `useReserveFromOccupied`, etc.), the report cache remained stale until natural expiry or a manual refetch trigger. Δ-21 adds a second `queryClient.invalidateQueries({ queryKey: ["report"] })` call inside `invalidateAll()`. Prefix-match invalidation flushes every report cache entry regardless of tab / range / `type`. 1-line frontend change; zero backend / contract / data impact.
- **Constraints introduced**: none.
- **Risk register link**: N/A — purely a client-side freshness fix.
- **Files changed**: `frontend/src/hooks/useTableMutations.js` (single 2-line addition inside `invalidateAll`).

### Δ-14a — Phase I UI polish pass 1 (CR-0015a)

- **Reason / customer approval**: Five UI corrections raised after CR-0015 closure smoke screenshot. Approved 2026-05-30 ("A.go").
- **Locked changes**:
  1. **Header**: drop "Back" text label and "Reports"→"Report". Header now shows `[← icon-only]  Report`.
  2. **Tabs**: replace Δ-14 green-bar + white-pill with **underline tabs** (Notion / Stripe style). Clean white bg with bottom border; active tab = orange `#F97316` bold text with a 3px orange underline; inactive tab = `#6B7280` gray, regular weight. (Refines C-27 visual lock.)
  3. **Date + Quick-filter**: merge into a single card (`DateRangeCard`). **Desktop/tablet (≥md)**: one row — calendar icon + From + To on the left; Today | Week | Download inline on the right. **Mobile (<md)**: two rows — From + To same row (compact), chips row below. `QuickFilterRow.jsx` retained as legacy file (not imported anywhere) — chips logic now embedded in `DateRangeCard.jsx`.
  4. **Room cards** default to **all collapsed** (previously first expanded). User taps a card header to expand its session list. (Reverses U-I-05 decision based on owner re-review.)
  5. **Day Wise table** polish: all `<th>` / `<td>` → `text-center`; vertical column dividers via `border-r` on every cell except the last; row hover state `bg-#FAFAFA`. Date column remains sticky-left on mobile horizontal scroll.
- **Constraints introduced**: none. (Refines C-27.)
- **Risk register link**: N/A — pure UI polish, no contract change.
- **Files changed**: `frontend/src/pages/ReportPage.jsx`, `frontend/src/components/report/ReportTabs.jsx` (rewritten), `frontend/src/components/report/DateRangeCard.jsx` (rewritten with embedded chips), `frontend/src/components/report/DayWiseTable.jsx` (rewritten with centred + dividers + hover).

### Δ-14 — Phase I: Reports & Export (CR-0015)

- **Reason / customer approval**: Original problem-statement deliverable (Phase I per roadmap). UI follows two locked reference screenshots: Current Date = expandable Room cards with 5-card Summary; Day Wise = flat 6-column table with sticky Date column. Approved 2026-05-30 with all 5 Stage 3 design questions answered (verbatim "a.2.yes" + 4 other responses).
- **Locked design decisions** (Stage 3):
  1. **Two tabs**: Current Date Report (cards) + Day Wise Report (flat table).
  2. **5-card Summary** on Current Date tab (Total Rooms / Total Sessions / Avg / Max / Min) with locked colour palette per C-27.
  3. **Day Wise = flat 6-column table**: `Date | Rooms | Sessions | Avg Time | Max Time | Min Time`; Date column sticky on mobile horizontal scroll.
  4. **Quick filters**: Today | Week | Download. "Week" = last 7 days inclusive of today.
  5. **Download menu** (single CTA → Radix dropdown with Excel / CSV / PDF) instead of 3 inline buttons.
  6. **Timezone**: Asia/Kolkata midnight boundaries (C-26). Picker dates are interpreted as IST calendar days; converted to UTC before Mongo query.
  7. **PDF library**: `reportlab` (default, no system libs needed).
  8. **Active tab pill**: white background + orange `#F97316` text (passes WCAG AA at small sizes; rejected pure orange-on-green per Stage 3 Q4).
  9. **Room card default**: first room expanded, rest collapsed.
  10. **URL state**: `tab`, `from`, `to` encoded in URL search params for shareability.
  11. **Both `waiting` and `occupied` session types are merged** in room totals (closes Flutter bug R-01 per doc 08 §4).
- **New endpoints**:
  - `GET /api/reports/current-date?from=…&to=…` → JSON (per-room summary + per-session list).
  - `GET /api/reports/day-wise?from=…&to=…` → JSON (per-day aggregation).
  - `GET /api/reports/{current-date,day-wise}/export?format={xlsx,csv,pdf}` → streamed download.
- **Constraints introduced**: **C-26** (IST midnight boundaries for report timezone), **C-27** (report visual style lock).
- **Risk register link**: R-01 (Flutter "occupied sessions excluded from report" bug) — fixed by including `type=="occupied"` in totals.
- **Files changed**: see `/app/docs/plans/phase_i_plan.md` §3 (full inventory).

### Δ-13c — Pre-breakfast filter row simplification (CR-0014c)

- **Reason / customer approval**: Customer noticed (2026-05-30) that
  the three mode tabs (Not Arrived / Waiting / Seated) were visible
  pre-breakfast even though no Reserved/Occupied tables can exist
  before service starts, making the tabs unusable. Discussion
  identified that simply hiding tabs leaves a 144 px search input
  floating awkwardly alone in the row on tablet/mobile. Customer
  picked **Option B** (hide tabs, search auto-grows to fill its row
  pre-breakfast) with the operational rationale: pre-breakfast the
  hostess uses search to find category-tagged tables during the
  category-tagging pass before service starts. Approved 2026-05-30
  by customer: "B) Hide tabs only; promote search to full-width in
  its row pre-breakfast (auto-grow to fill). … A) Open CR-0014c,
  write the Stage 2 discovery doc, and implement the fix (full
  7-stage flow). -- update the docs regarding the change."
- **Locked design decisions** (Stage 3):
  1. **`<ModeTabs />` is hidden pre-breakfast** via a
     component-level self-gate (`if (!breakfastStarted) return null`)
     — mirrors the pre-existing pattern in
     `CategoryFilterChips.jsx` line 25.
  2. **`<SearchField />` stays visible pre-breakfast** and is
     width-responsive to `breakfastStarted`:
     - Desktop (≥xl, row 1): pre-breakfast `w-full max-w-md`
       (~448 px), centred in its `flex-1` container.
       Post-breakfast: `w-[144px]` (unchanged from Δ-13b).
     - Tablet (md→xl, row 2): pre-breakfast `flex-1` so the
       input fills the whole row 2. Post-breakfast: the existing
       3-section flex layout (tabs LEFT · search CENTRE · chips
       RIGHT) reasserts via Δ-13b.
     - Mobile (<md, row 2): pre-breakfast renders the
       always-expanded `flex-1` input variant (no icon-collapse
       interaction). Post-breakfast: the existing
       `mobileSearchExpanded` icon-collapse state machine resumes.
  3. **`<CategoryFilterChips />` is unchanged** — it already
     self-gates on `breakfastStarted`.
  4. **`selectedMode` is cleared to `null`** on
     `useResetApp.onSuccess` AND `useStartBreakfast.onSuccess`.
     Prevents a pre-breakfast-bug-era active tab from silently
     surviving into the next service cycle.
- **Constraints introduced**: **C-25** (filter-control self-gate
  convention). Amends C-22 (mode-clear hooked into lifecycle
  mutations).
- **Risk register link**: N/A — pure UI polish, no contract change,
  no backend, no schema.
- **Files changed**:
  - MOD: `frontend/src/components/appbar/ModeTabs.jsx`
    (+`breakfastStarted` selector, +early return guard).
  - MOD: `frontend/src/components/appbar/SearchField.jsx`
    (+`breakfastStarted` selector, +width variants per breakpoint,
    +always-expanded mobile branch pre-breakfast).
  - MOD: `frontend/src/components/layout/AppBar.jsx`
    (mobile row 2 skips icon-collapse render path pre-breakfast;
    tablet row 2 collapses to single search element pre-breakfast).
  - MOD: `frontend/src/hooks/useTableMutations.js`
    (`useResetApp` + `useStartBreakfast` `onSuccess` clear
    `selectedMode`).
  - DOC: `docs/CHANGELOG.md` (this entry), `docs/CONSTRAINTS.md`
    (C-25 + C-22 amendment note), `docs/discovery/cr_0014c_discovery.md`
    (NEW), `docs/plans/cr_0014c_plan.md` (NEW),
    `memory/CR_LEDGER.md` (CR-0014c row), `memory/UNKNOWNS.md`
    (U-H-05..08 RESOLVED), `memory/AGENT_HANDOFF.md`,
    `memory/PRD.md`, `README.md`.



### Δ-13b — Phase H polish pass 2: 5 UI corrections (CR-0014b)

- **Reason / customer approval**: Five corrections raised after
  reviewing the Δ-13a build on iPhone (375×667) and iPad (768×1024)
  viewports: (1) pill radius too round vs Reset button, (2) mobile
  search icon belongs in tabs row (not chips row) with search-expand
  hiding tabs instead of chips, (3) mobile chips should be centred,
  (4) tablet row needs explicit 3-section distribution (tabs LEFT,
  search CENTRE, chips RIGHT), (5) tablet row needs top padding from
  brand row. Approved 2026-05-30 by customer ("approved").
- **Migration behaviour**:
  1. All `rounded-full` pills (tabs, chips, desktop search input,
     mobile-expanded search input) → `rounded-md` to match the Reset
     button. Mobile **collapsed** search-icon button keeps
     `rounded-full` (it is meant to be a circle by spec).
  2. Mobile layout swapped:
     - Row 2 (tabs row) now hosts tabs + circular 🔍 icon (right).
     - On expand: tabs hide, search input fills Row 2.
     - Row 3 (chips row) is unaffected by expand — chips stay
       visible so hostess can filter while typing.
  3. Mobile chips row uses `justify-center` via new `centerOnMobile`
     prop on `<CategoryFilterChips>`.
  4. Tablet row rebuilt as 3-section flex:
     `<div shrink-0><ModeTabs/></div>`,
     `<div flex-1 justify-center><SearchField/></div>`,
     `<div shrink-0><CategoryFilterChips/></div>`.
  5. Tablet row padding `pt-1` → `pt-3`.
- **Risk register link**: N/A.
- **Constraints touched**: none (pure UI polish).
- **Files changed**:
  - MOD: `frontend/src/components/appbar/ModeTabs.jsx`
  - MOD: `frontend/src/components/appbar/SearchField.jsx`
  - MOD: `frontend/src/components/appbar/CategoryFilterChips.jsx`
    (+ optional `centerOnMobile` prop)
  - MOD: `frontend/src/components/layout/AppBar.jsx`



### Δ-13a — Phase H polish: 6 UI corrections (CR-0014a)

- **Reason / customer approval**: Right after Δ-13 shipped, customer
  raised 6 polish items on the new AppBar + Waiting view (1) pill
  geometry inconsistent (chips smaller than tabs/search), (2) "All"
  tab redundant — clicking an already-active tab should toggle it
  off, (3) chip click feels laggy due to `disabled` + `opacity-60`
  fade during PATCH, (4) search field too wide on desktop, (5) mobile
  layout breaks — tabs should always be visible; search lives with
  chips not tabs; expanding search must hide chips, not tabs,
  (6) Waiting mode should use vertical responsive grid (flat, no
  sections, no dividers, no NR header — per doc 06 §5.1 spirit) instead
  of horizontal scroll. Approved 2026-05-30 by customer ("1. default …
  2. yes 3. approve").
- **Migration behaviour**:
  1. **Unified pill geometry**: `ModeTabs`, `SearchField` (desktop),
     `CategoryFilterChips` all use `rounded-full px-3 py-1 text-xs`.
  2. **"All" tab dropped**: 3 tabs only (Not Arrived / Waiting /
     Seated). Clicking the active tab clears `selectedMode` back to
     `null` (no tab visually highlighted = "show all").
  3. **Optimistic chip toggle**: `useToggleCategoryFilter` now updates
     `useAppStore.appState.active_category_filters` in `onMutate`
     before firing the PATCH. Snapshot stored in mutation context;
     rolled back in `onError`. UI feels instant.
  4. **Search width**: desktop `w-[240px]` → `w-[144px]`. Mobile icon
     remains a 28×28 circle.
  5. **Mobile layout rebuilt**: Row 1 brand + actions. Row 2 tabs only
     (always visible, h-scroll if narrow). Row 3 chips + circular 🔍
     icon (right). Tap icon → chips swap out, search input fills the
     row; ✕ restores chips. State `mobileSearchExpanded` lives in
     `<AppBar>`, passed as props to stateless `<SearchField>`.
     Desktop ≥xl: search **centred** between left brand+tabs cluster
     and right chips+actions cluster.
  6. **Waiting view flat grid**: removed horizontal-scroll branch in
     `TableGrid`. Re-uses existing `<SectionGrid>` on `flat` (the
     combined+sorted regular+dynamic list from `useFilteredTables`).
     Same responsive cell sizing as other modes.
- **Risk register link**: N/A — pure UI polish.
- **Constraints touched**: none new; conforms to C-21..C-24.
- **Files changed**:
  - MOD: `frontend/src/components/appbar/ModeTabs.jsx`
  - MOD: `frontend/src/components/appbar/SearchField.jsx`
  - MOD: `frontend/src/components/appbar/CategoryFilterChips.jsx`
  - MOD: `frontend/src/components/layout/AppBar.jsx`
  - MOD: `frontend/src/components/grid/TableGrid.jsx`
  - MOD: `frontend/src/hooks/useTableMutations.js`



### Δ-13 — Phase H: Search, Filtering & Categories (CR-0014)

- **Reason / customer approval**: Phase H of the migration roadmap.
  Adds the 3 filter dimensions specified in
  `/app/docs/06_search_filtering.md` to the React frontend. Backend
  endpoint `POST /api/tables/categories/bulk` already existed from
  Phase F. Approved 2026-05-30 by customer ("1. customer (owner) +
  E1 agent (implementer) / 2.5 option a / 3. approved").
- **Locked design decisions**:
  1. **Search semantics**: matches table `code` only (Flutter parity).
     `tableNumber` and `comments` are NOT consulted, despite the
     README claiming otherwise. Doc 06 §3.3.
  2. **Client-only filter state**: `selectedMode` and `searchQuery`
     live in Zustand, are NOT persisted across reloads, and never
     round-trip to the backend. Only `active_category_filters` is
     server-persisted (already in `app_state` since Phase D).
  3. **`Waiting` mode sort**: by raw `waiting_start_time` ASC
     (oldest first → longest waiting on the left). Skew-immune
     (C-23). Inherits lesson from CR-0013a.
  4. **"All" mode sort within a section**: tuple
     `(statusPriority, extractNumber(code))` where status priority is
     `available=0, reserved=1, occupied=2`. This means when R#005
     flips from available → reserved, it visually leapfrogs to the
     reserved cluster within Section 0. Picked over "stable positions"
     by the customer (Stage 3 Q2.5 Option A) for full Flutter parity.
  5. **Responsive AppBar**: 1 row at ≥1280px, 2 rows at 768-1279px,
     3 rows at <768px. Reset + Report icon stay top-right on every
     viewport. On <768px, search collapses to icon + expand interaction.
- **Constraints introduced**: C-21 (id-only search), C-22
  (client-only `selectedMode` + `searchQuery`), C-23 (`Waiting` sort
  by raw timestamp ASC), C-24 ("All" mode re-sort by status priority).
- **Files changed**:
  - NEW: `frontend/src/utils/formatRoomId.js`
  - NEW: `frontend/src/hooks/useFilteredTables.js`
  - NEW: `frontend/src/components/appbar/ModeTabs.jsx`
  - NEW: `frontend/src/components/appbar/SearchField.jsx`
  - NEW: `frontend/src/components/appbar/CategoryFilterChips.jsx`
  - NEW: `tests/e2e/phase_h_filtering.spec.ts` (authored, not run)
  - MOD: `frontend/src/store/useAppStore.js` (+selectedMode, +searchQuery, +setters)
  - MOD: `frontend/src/hooks/useTableMutations.js` (+useToggleCategoryFilter)
  - MOD: `frontend/src/api/mutations.js` (+toggleCategoryFilter API call)
  - MOD: `frontend/src/components/layout/AppBar.jsx` (responsive 1/2/3-row layout)
  - MOD: `frontend/src/components/grid/TableGrid.jsx` (consumes useFilteredTables; horizontal scroll for Waiting mode; AddExtra visibility gated on `selectedMode === null`)



### Δ-12a — Phase G hotfix cosmetic patch: floor card timers at zero

- **Reason / customer approval**: Right after Δ-12 shipped, customer
  reported card timers occasionally display `-2s` / `-1 Min`
  immediately after reserve/assign actions. Diagnosed as **clock
  skew** between the Kubernetes preview container and the customer's
  device clock — a previously latent issue that Δ-12 unmasked (same
  pattern as how Phase G's tick unmasked the TZ bug).
  Owner approved a **cosmetic-only floor at zero** as the short-term
  fix: "For now, simply prevent negative timer values from being
  displayed".
- **Migration behaviour**:
  - `formatElapsedMin()` and `formatWaiting()` in `time.js` now apply
    `Math.max(0, ...)` to the computed delta. A timer reading that
    would have been `-2s` is rendered as `0s`. Once the client clock
    catches up to the server clock, the timer ticks forward normally.
  - **No backend changes.** Server-side `waiting_sessions.seconds`
    is computed from `now_server − start_server` (same machine, no
    skew) and is unaffected — reports remain accurate.
  - No new constraints; this is a UI floor, not a contract change.
- **Files changed**:
  - MOD: `frontend/src/utils/time.js` (+2 `Math.max(0, ...)` calls)
- **Follow-up**: Proper fix tracked as deferred follow-up (server
  clock-skew compensation via a `useServerClockSkew` hook). To be
  considered alongside Phase H scoping. Owner agreed cosmetic floor
  is acceptable until then.


- **Flutter behaviour**: N/A (infrastructure change).
- **Migration behaviour**: Introduced document hierarchy with explicit
  responsibilities: `README.md` (entrypoint), `PRD.md` (product baseline),
  `AGENT_HANDOFF.md` (operational continuity), `SOURCE_OF_TRUTH.md`
  (document ownership). Clear separation between long-term stable knowledge
  and short-term operational state.
- **Risk register link**: N/A (process improvement).

### Δ-04 — Card design specification (colors and category coding)

- **Reason / customer approval**: Customer provided Flutter reference
  screenshots and specified exact card format, color coding, and category
  priority rules. Approved 2026-05.
- **Flutter behaviour**: Cards use a grey palette when no category is assigned.
  Category assignment tints the card background and adds a colored border
  (priority: VIP green > Email orange > Complain yellow). Internal elements
  (badge, "+", text, "Waiting" bar, "Clear" bar) never change color.
- **Migration behaviour**: Exact parity. Full spec in
  `/app/docs/22_card_design_spec.md`.
- **Risk register link**: N/A (visual parity, no behaviour change).

## Implicit fixes (not Δ — they fix a bug that breaks parity itself)

These are technical fixes to make the migration possible at all; they
restore intended behaviour rather than change it. Documented for
traceability but not counted as Δ.

### IF-01 — Unify the two waiting-session key prefixes

- **Source**: Risk R-01 in `/app/docs/11_migration_risks.md`.
- **Flutter**: `_saveWaitingTime` writes to `waiting_time_<id>` with `|`
  separator; `_TableDialogState.saveWaitingTime` writes to
  `waitingtime_<id>` with `:` separator. The report only reads the first.
- **Migration**: Single `waiting_sessions` collection with a `type`
  discriminator (`"waiting"` for Reserved→Occupied; `"occupied"` for
  Occupied→Reserved/Reassign).
- **Effect on the hostess**: reports now correctly include all sessions
  (i.e. report numbers may **go up**). This is **intended correction**, not
  a parity break.

### IF-02 — Escape user input in server-side search

- **Source**: Risk R-12 / G-05.
- **Flutter**: Searches against in-memory `String.contains`; no escaping
  needed.
- **Migration**: Backend uses `re.escape(query)` before `$regex` to prevent
  injection. The matching set is **identical** to Flutter's `contains`
  semantics.

(End of file. New entries appended below.)

### Δ-05 — Phase F dialog UI specification (locked decisions)

- **Reason / customer approval**: Customer provided dialog UX specification
  and answered five clarification questions during Phase F kickoff.
  Approved 2026-05-29.
- **Flutter behaviour**: Single dialog implementation in `_TableDialogState`
  (main.dart) routes by status with mixed inline conditionals.
- **Migration behaviour** — locked design decisions:
  1. **Close form comment** is a single-line `<Input>` (not multi-line textarea).
  2. **Reserved/Occupied dialogs pre-fill** with the table's current
     reservation data (adult, children, comments, location_type, table_number).
  3. **Reserve-from-Occupied** is treated as a same-party edit: the form
     pre-fills with the seated party's data so the hostess only adjusts what
     changed. Backend behaviour unchanged (still clears `occupied_time` and
     sets fresh `reservation_time`).
  4. **Location** field maps to existing `location_type: "indoor" | "outdoor"`
     enum — no backend payload change.
  5. **"Room Number"** label in dialog header displays the table's `code`
     (e.g. `R#012`, `T-12`). No new `room_number` field is introduced; the
     existing free-text `table_number` payload field continues to absorb the
     hostess's table-label entry.
- **Risk register link**: N/A (UX specification, no behaviour change).
- **Implementation**: `frontend/src/components/dialog/` (TableDialog +
  AvailableForm + ReservedForm + OccupiedForm + DialogFieldGroup +
  AddDynamicTableDialog).

### Δ-06 — Optimistic concurrency via If-Match header

- **Reason / customer approval**: Required by PRD §4 (optimistic CC).
  Approved as part of Phase F implementation 2026-05-29.
- **Flutter behaviour**: Single-device app, no concurrency concerns.
- **Migration behaviour**: All Phase F mutations send `If-Match: <version>`
  HTTP header carrying the table's current version. Backend already enforces
  this in Phase D's service layer. On `409 Conflict` the frontend shows a
  toast `"Table state changed — refreshing"` and invalidates the `['tables']`
  query so the user sees the latest state. No silent retry — surface
  conflicts to the hostess.
- **Risk register link**: Mitigates R-CC-01 (concurrent multi-device edits;
  only relevant once Mode B / API provider is added but applied uniformly).

### Δ-07 — Pre-breakfast tap semantics

- **Reason / customer approval**: Customer specification 2026-05-29 +
  pre-existing Flutter parity (`docs/02_business_workflows.md §2.2`).
- **Flutter behaviour**: Same — tap pre-breakfast toggles selection; tap
  post-breakfast opens dialog.
- **Migration behaviour**: Identical UX. Selection state lives in a
  client-only Zustand store (`useSelectionStore`) and is cleared on
  `Start Breakfast` and `Reset`. Selection blue border `#2196F3` overrides
  category border colour while selected (background tint preserved).
- **Risk register link**: N/A (parity).

(End of file. New entries appended below.)

### Δ-09 — Phase F UI/UX polish (CR-0011)

- **Reason / customer approval**: Customer raised 8 visual/UX gaps via
  screenshots 2026-05-29; design Qs answered same day; approved 2026-05-29.
- **Flutter behaviour**: Reference Flutter UX (category panel pushes
  content, dialog header is table code only, location label inline,
  cards uniform height, NR label visible, comment icon when present).
- **Migration behaviour** — locked design decisions:
  1. Dialog header shows only `table.code`; the "ROOM NUMBER" caption
     introduced in Δ-05 #5 is **removed** (Δ-05 #5 amended).
  2. `Location  ◯ Indoor  ◯ Outdoor` rendered as a single inline row.
  3. Card sizing: `aspect-ratio: 4/5` baseline, `min-height: 130px`,
     `max-height: 180px`, `grid-auto-rows: 1fr`, `overflow: hidden` +
     `truncate` on internal text. Agent manages ratio based on content +
     responsiveness (no strict Flutter ratio).
  4. NR label at `px-3 pt-3 pb-1`, text-sm font-semibold, `#424242`.
  5. `<DottedDivider>` immediately above `<AddExtraTableButton>`.
  6. Comment icon (`MessageSquare`, 12px, `#6B7280`) on the right of the
     table-number row in Reserved/Occupied cards iff
     `table.comments?.trim()` is truthy.
  7. Category panel converted from `sticky top-[60px] z-40` to
     normal-flow at `<HomePage>` root — pushes content instead of
     overlaying.
  8. Bulk category mutation uses TanStack `onMutate` for atomic
     optimistic update via `useAppStore.applyBulkCategories()` +
     `restoreCategoriesSnapshot()` rollback. `useSelectionStore.clear()`
     fires in `onMutate` so the panel auto-hides instantly.
  9. **OccupiedForm pre-existing bug**: Reserve-from-Occupied and
     Reassign now pass `includeComments: true` to `buildPayload`.
     Without this fix the comment field rendered but its value was
     never sent.
- **Risk register link**: N/A (parity-polish + minor UX bug).

### Δ-10 — Card layout & typography unification (CR-0012)

- **Reason / customer approval**: Customer flagged 4 visual gaps via
  screenshots after Δ-09 shipped (overflow at narrow viewports,
  inconsistent vertical gap across viewports, oversized people-icon row,
  too-large gap between divider and NR label) plus 2 latent issues
  surfaced in the same screenshots (action-bar clipping, time-string
  bleed-through). Approved 2026-05-29.
- **Migration behaviour** — locked design decisions:
  1. **Card sizing**: dropped `aspect-ratio: 4/5`, `min-height: 130px`,
     `max-height: 180px` from the wrapper. Replaced with
     `grid-auto-rows: minmax(135px, auto)` on `<SectionGrid>`. Cards
     size to content with a sensible floor; every row in a section is
     uniform per CSS Grid auto-row rule. No more aspect-ratio/max-height
     fight, no more content clipping.
  2. **Typography unified to 11px scale**:
     - People icon: 14px → **11px**
     - Guest count: text-sm (14px) → **text-[11px] font-semibold**
     - Time, table_number, location, code badge, action bar: all **text-[11px]**
     - Comment icon: 12px → **11px**
     - All elements use `leading-none` / `leading-tight` for compact rows.
  3. **Action bar height-lock**: `Waiting` / `Clear` bar uses
     `shrink-0` + `py-1` so the bar always keeps its full height.
     Content above shrinks before the bar does.
  4. **Time string always shown** (per Q-B) above the action bar with
     `truncate` to clip on extreme overflow rather than push the bar.
  5. **NR label gap**: `pt-3` → `pt-0.5` (kept `pb-1`). `<DottedDivider>`
     margin: `my-4` → `my-2`.
- **Risk register link**: N/A (parity-polish).
- **Constraints touched**: Amends Δ-09 #3 (card sizing rule). Effectively
  supersedes the aspect-ratio approach without bumping the C-10 chrome
  lock (chrome colours still locked).

### Δ-12 — Phase G hotfix: UTC-aware timestamps (CR-0013)

- **Reason / customer approval**: Customer (IST viewer) reported a
  just-reserved card showing `8:46 AM` + `330 Min 17s` instead of the
  real local time and a ~few-second elapsed counter. Live API capture
  confirmed two stacked bugs:
  1. `reservation_time` was pre-formatted server-side as
     `"H:MM AM/PM"` using **server UTC clock**, so IST hostesses
     read a wall-clock value 5h30m behind reality.
  2. `waiting_start_time` and `occupied_time` were serialised as
     **naïve** ISO strings (no `+00:00`/`Z` suffix). JavaScript
     `new Date(...)` parses naïve ISO as **local time**, producing a
     phantom delta of exactly the viewer's TZ offset
     (`330 Min = 5h30m = IST−UTC`).
  Approved 2026-05-30 by customer ("1. Default: customer (owner) +
  E1 agent (implementer) / 2. yes / 3. approved").
- **Migration behaviour** — locked design decisions:
  1. **Server emits all `datetime` fields with explicit offset.**
     `TableDoc` (and `WaitingSessionDoc`, `AppStateDoc`) datetime
     fields run through a `field_validator` that coerces any naïve
     datetime read from Mongo to `tzinfo=UTC`. Pydantic's default
     JSON serialiser then emits `.isoformat()` → e.g.
     `"2026-05-30T08:46:09.109000+00:00"`.
  2. **`reservation_time` field type changes from `str` → `datetime`.**
     Server writes `now_utc()` directly. The
     `_format_clock_time()` helper is removed from the service layer.
     MongoDB validator updated: `reservation_time` bsonType
     `["string","null"]` → `["date","null"]`.
  3. **Client formats display strings locally.** New
     `formatReservationTime(iso)` in `time.js` formats with the
     viewer's local TZ. `time.js` also adds a **defensive guard**:
     if the input string lacks `Z`/`+`/`-` after `T`, appends `Z`
     before parsing, so a regression in #1 above can't fully
     resurface the bug on existing clients.
- **Risk register link**: Mitigates a latent contract gap in C-15
  (server was authority but spoke ambiguous dialect). Pre-existing
  since Phase D; made visible only by Phase G's tick.
- **Constraints introduced**: **C-19** (all API datetime fields are
  tz-aware ISO-8601 with explicit offset), **C-20** (server emits
  ISO instants only — never pre-formatted display strings like
  `"8:46 AM"`).
- **Files changed**:
  - MOD: `backend/models/tables.py` — `reservation_time: Optional[str]`
    → `Optional[datetime]`; field_validators coerce naïve→UTC for the
    5 datetime fields.
  - MOD: `backend/services/tables_service.py` — drops
    `_format_clock_time()`; writes `now_utc()` to `reservation_time`
    in both `reserve()` and `reserve_from_occupied()`.
  - MOD: `backend/scripts/seed_v1.py` — validator schema for
    `reservation_time` updated to `["date","null"]`.
  - MOD: `frontend/src/utils/time.js` — defensive `Z` append + new
    `formatReservationTime(iso)` helper.
  - MOD: `frontend/src/components/card/ReservedCard.jsx` — renders
    `formatReservationTime(table.reservation_time)`.
  - MOD: `tests/e2e/phase_g_clock.spec.ts` — tighter assertion;
    immediately after reserve the waiting node MUST NOT match
    `/^\d{3,} Min/` (the IST-offset signature).


### Δ-11 — Phase G timer & polling strategy (CR-0010)

- **Reason / customer approval**: Phase G of the migration roadmap.
  Per doc 16 (real-time strategy), the React port matches Flutter's
  per-card timer behaviour via a global 1s tick + 10s REST polling.
  Approved 2026-05-30 by customer ("1. Default: customer (owner) +
  E1 agent (implementer) / 2. yes / 3. approved").
- **Flutter behaviour**: Per-card local `Timer.periodic(1s)` updates
  the elapsed/waiting strings; state persists in SharedPreferences;
  no cross-device sync (single device).
- **Migration behaviour** — locked design decisions:
  1. **Polling interval**: `10000ms`, configurable via
     `REACT_APP_POLL_INTERVAL_MS` (default `10000`).
  2. **Pause on hidden tab**: when `document.visibilityState === 'hidden'`
     polling pauses; on focus, the tick force-bumps and polling resumes.
  3. **Tick location**: single Zustand store field `tick` + `bumpTick()`
     in `useAppStore`. One global `setInterval(1000)` mounted in
     `useTimerTick` from `HomePage`. Cards subscribe to `tick` via
     selector so only timer-bearing cards re-render per second.
  4. **No "last refreshed" badge**: silent refresh; cards updating
     live is the visible cue.
  5. **Reconcile-on-mount**: `useTables` uses TanStack Query
     `staleTime: 0` (drops the previous `5000`) so mount triggers an
     immediate fresh fetch.
  6. **Mutation-aware poll pause**: `useTables` consumes
     `useIsMutating()` from `@tanstack/react-query`; when any
     mutation is pending, `refetchInterval` returns `false` and
     `refetchOnWindowFocus` is suppressed. Polling resumes on next
     mutation settle.
- **Risk register link**: Mitigates R-G-01 (tab throttling — addressed
  by visibilitychange handler), R-G-02 (poll churn during long
  mutations — addressed by mutation pause), R-G-03 (refetch double-fire
  — addressed by single `refetchOnWindowFocus: true` + interval).
- **Constraints introduced**: C-15 (server is start-time authority),
  C-16 (tick is at-most-once-per-second, no catch-up), C-17 (cards
  subscribe to own slice + tick only), C-18 (polling pauses during
  in-flight mutations).
- **Files changed**:
  - NEW: `frontend/src/hooks/useTimerTick.js`
  - NEW: `tests/e2e/phase_g_clock.spec.ts`
  - NEW: `tests/e2e/phase_g_reload.spec.ts`
  - NEW: `tests/e2e/phase_g_two_tab.spec.ts`
  - MOD: `frontend/src/store/useAppStore.js` (+`tick`, +`bumpTick`)
  - MOD: `frontend/src/hooks/useTables.js` (+`refetchInterval`,
    +`refetchOnWindowFocus`, +mutation-pause, `staleTime: 0`)
  - MOD: `frontend/src/hooks/useTableMutations.js` (+exported
    `useIsAnyMutationPending` helper)
  - MOD: `frontend/src/components/card/ReservedCard.jsx`
    (subscribe to `tick`, derive `waitingDisplay` via `useMemo`)
  - MOD: `frontend/src/components/card/OccupiedCard.jsx`
    (subscribe to `tick`, derive `elapsedDisplay` via `useMemo`)
  - MOD: `frontend/src/pages/HomePage.jsx` (mount `useTimerTick()`)


### Δ-15 — Brand asset: MyGenie logo in header + initial favicon (CR-0016)

- **Reason / customer approval**: Owner supplied a MyGenie brand logo (green-hat + orange "ug" face PNG) and requested it appear in the header and as the favicon. Approved 2026-06-01 (verbatim: "i attached the mygenie logo -- need to put this logo in the header as well as favicon -- summarize the changes").
- **Flutter behaviour**: N/A — Flutter app's icon set was not part of this migration scope.
- **Migration behaviour** — locked changes:
  1. **Asset committed** at `frontend/public/mygenie-logo.png` (1.9 KB).
  2. **Header brand cell** in `frontend/src/components/layout/AppBar.jsx`: replaced the placeholder `<div style="background:#424242">MG</div>` 36×36 square with an `<img src="/mygenie-logo.png" alt="MyGenie Hostess logo" class="rounded-lg shrink-0 object-contain" style="width:36;height:36">`. `data-testid="app-logo"` preserved so Playwright targets continue to resolve.
  3. **Favicon + apple-touch-icon** added in `frontend/public/index.html` via `<link rel="icon" type="image/png" href="%PUBLIC_URL%/mygenie-logo.png">` and matching `apple-touch-icon`. `<title>` updated "Emergent | Fullstack App" → "MyGenie Hostess". Meta description updated to "MyGenie Hostess — table management".
- **Constraints introduced**: none.
- **Risk register link**: N/A — visual asset change.
- **Files changed**: `frontend/public/mygenie-logo.png` (NEW), `frontend/src/components/layout/AppBar.jsx` (MOD), `frontend/public/index.html` (MOD).

### Δ-15a — Favicon-only swap to dedicated favicon asset (CR-0016a)

- **Reason / customer approval**: Owner provided a separate higher-resolution PNG specifically for favicon use and asked to point only the favicon (not the header) at it. Approved 2026-06-01 (verbatim: "for favicon -- we need to use this image that i attached -- remember only for favicon").
- **Migration behaviour**:
  1. New asset committed at `frontend/public/favicon.png` (28.4 KB).
  2. The two `<link>` tags in `frontend/public/index.html` (`rel="icon"` and `apple-touch-icon`) repointed from `/mygenie-logo.png` → `/favicon.png`.
  3. `AppBar.jsx` header `<img>` remains pointed at `/mygenie-logo.png` (unchanged from Δ-15) — explicit owner directive: "remember only for favicon".
  4. Frontend restarted because CRA's dev server expands `%PUBLIC_URL%` at server boot, not on hot reload.
- **Constraints introduced**: none.
- **Risk register link**: N/A.
- **Files changed**: `frontend/public/favicon.png` (NEW), `frontend/public/index.html` (MOD — 2 `<link>` href values).

### Δ-17 — UI polish: sticky category panel + remove Emergent badge + Add-Extra padding + "+" icon size (CR-0018)

- **Reason / customer approval**: Four pre-breakfast UX issues raised by owner 2026-06-01: (1) the category-assignment panel scrolled out of view when the hostess scrolled to lower sections (R#403+) to tag tables; (2) the "Made with Emergent" floating pill should not appear; (3) the "Add Extra Table" button felt too short; (4) the table-card "+" icon felt slightly oversized. Approved 2026-06-01 (verbatim: "1.option A  2. ok  3.40px is good  -- approved").
- **Migration behaviour** — locked design decisions:
  1. **Sticky pre-breakfast category panel (Option A)**: `<CategoryMultiSelectPanel />` lifted out of `pages/HomePage.jsx` and mounted inside `<AppBar>` as a 4th row, gated on `!breakfastStarted`. The panel inherits the existing `sticky top-0 z-50` of the header — it now stays pinned below the brand/search rows when the grid scrolls. The panel self-gates internally on `selectedCodes.length === 0`, so it only renders when there is something to assign. Verified: panel `bounding_box().y === 62` after `window.scrollTo(0, 4000)`. Now-unused `useAppStore`/`breakfastStarted` imports trimmed from `HomePage.jsx`.
  2. **Remove "Made with Emergent" branding**: deleted the runtime loader `<script src="https://assets.emergent.sh/scripts/emergent-main.js">` from `public/index.html`, and the inline `<a id="emergent-badge">` block (the entire 178×40 fixed-position floating pill at bottom-right). A hidden empty `<a id="emergent-badge" style="display:none !important">` stub anchor was retained as a defensive no-op so any external code that probes `document.querySelector('#emergent-badge')` does not throw. **Caveat flagged to owner**: this is an Emergent platform asset; the platform may re-inject it on rebuilds — owner accepted this trade-off ("ok").
  3. **Add Extra Table button padding**: `AddExtraTableButton.jsx` `py-3` → `py-4`. Button now ~56 px tall — comfortably above 44 px touch-target minimum. Dashed-border style and `Plus` icon size unchanged.
  4. **Table-card "+" icon size**: `AvailableCard.jsx` circle container 44×44 → **40×40**. `Plus` glyph size kept at 20 px so the icon stays prominent inside the smaller fill. Measured plus-icon bounding box at 40 × 40 post-fix.
- **Constraints introduced**: none. The sticky-stack pattern (header z-50, optional sub-row z-50) reuses C-21..C-25 conventions; no new invariant.
- **Risk register link**: N/A — pure UI polish, zero contract/backend/data impact.
- **Files changed**:
  - MOD: `frontend/src/components/layout/AppBar.jsx` (import + mount `CategoryMultiSelectPanel` as gated 4th header row).
  - MOD: `frontend/src/pages/HomePage.jsx` (drop panel mount + unused `useAppStore` import + `breakfastStarted` selector).
  - MOD: `frontend/public/index.html` (remove `emergent-main.js` script + inline badge anchor markup; keep hidden stub).
  - MOD: `frontend/src/components/controls/AddExtraTableButton.jsx` (`py-3` → `py-4`).
  - MOD: `frontend/src/components/card/AvailableCard.jsx` (plus-icon container 44 → 40).

### IF-03 — Env bootstrap: install `openpyxl` + `reportlab` + run Phase-C seed (CR-0017)

- **Source**: Owner-reported bug on fresh pod after pulling branch `Emergent_01_06_26_09_38` ("see check the tables are not loading" — UI showed "Failed to load tables. Please try again.").
- **Pre-existing condition (not a Δ — restores intended Phase-D/I behaviour)**:
  1. The bulk `pip install -r backend/requirements.txt` fails with `ResolutionImpossible` because `emergentintegrations==0.1.2` pins `litellm 1.80.0` (sourced from an Emergent-internal wheel URL) and the wheel has no distribution matching this pod's architecture. Because pip's resolver aborts the entire run on first conflict, *no other* requirements got installed — including `openpyxl` (Phase D' bulk-import dep) and `reportlab` (Phase I PDF-export dep). The backend supervisor consequently crashed at import time (`ModuleNotFoundError: openpyxl` → after fix, then `ModuleNotFoundError: reportlab`), and `GET /api/tables` returned 502 at the ingress.
  2. The fresh pod's MongoDB had never been seeded — `tables` collection was empty even after backend recovery, so the API returned `200 []` and the frontend rendered the "Failed to load tables" empty-error state.
- **Fix applied**:
  1. `pip install openpyxl` (3.1.5 + et-xmlfile 2.0.0).
  2. `pip install reportlab` (4.5.1).
  3. `sudo supervisorctl restart backend` — backend boots cleanly, MongoDB ping OK.
  4. `cd /app/backend && python -m scripts.seed_v1` (the idempotent Phase-C seed) — inserted 177 regular tables (R#001-025, R#104-138, R#203-241, R#301-341, R#403-439) and created the singleton `app_state` document.
- **Effect on the hostess**: `GET /api/tables` → 200 with 177 rows; UI renders the full floor plan; reports remain empty until the first service runs (waiting-sessions preserved across resets per C-06).
- **Open follow-up** (promoted to deferred backlog in AGENT_HANDOFF): `requirements.txt` should drop `emergentintegrations==0.1.2` and `litellm 1.80.0` (neither is used by MyGenie runtime — verified by `grep -r emergentintegrations backend/`) so future `pip install -r requirements.txt` succeeds on the pod's arch in a single shot. Not done in this CR to avoid touching `requirements.txt` without explicit owner sign-off (per environment-protection rule about not rewriting deps files).
- **Constraints introduced**: none.
- **Files changed**: none (env-only fix — packages installed via pip; data inserted via existing `scripts/seed_v1.py`).



### Δ-18 — First-second timer stall fix: phase-realign global tick on Reserve (CR-0019)

- **Reason / customer approval**: Owner reported 2026-06-01 — *"Reserve Table → Timer shows 0s → Stays at 0s for ~2 seconds → Then starts counting normally (1s, 2s, 3s)"*. Stage 2 diagnosed as interval-phase aliasing between the shared `setInterval(1000)` (anchored at `<HomePage>` mount) and `Math.floor((Date.now() − waiting_start_time) / 1000)`. Worst case the next "natural" beat of the global tick fires 999 ms after Reserve — elapsed still floors to `0` — so "1s" only appears at the beat AFTER that (~1.999 s post-click). Approved 2026-06-01 by customer with verbatim "1a / 2a / 3a" (all 3 timer-starting mutations in scope; include `resyncTick()` phase realign; proceed to implementation).
- **Migration behaviour** — locked design decisions:
  1. **Global tick interval handle hoisted to module scope** in `useTimerTick.js`. Preserves the single-fanout architecture (C-17) — still ONE `setInterval`, not per-card — while letting an exported function manipulate the interval from outside React.
  2. **`resyncTick()` exported from `useTimerTick.js`**: synchronously calls `useAppStore.getState().bumpTick()` (forces one immediate re-render of all timer-bearing cards) AND, if the interval is currently running (i.e. tab is visible), clears + restarts it so the next beat lands at `Date.now() + 1000`. When the tab is hidden the interval is already stopped — `resyncTick()` still bumps the tick (harmless), and the visibilitychange→visible handler restarts the interval cleanly on next focus. C-16 at-most-once-per-second cadence is preserved (the restart cancels the pending beat then schedules a new one ~1 s out).
  3. **Three mutation hooks call `resyncTick()` in `onSuccess`**:
     - `useReserveTable` — Available → Reserved (starts a waiting timer).
     - `useReassignTable` — Occupied → Reserved (restarts the waiting timer).
     - `useReserveFromOccupied` — Occupied → Reserved (starts a fresh waiting timer).
     The `Math.floor` formula in `utils/time.js` is **unchanged**.
  4. **Out of scope**: Assign (starts an OCCUPIED minute-timer; aliasing exists but is invisible at minute granularity). Owner explicitly scoped 1a = the three waiting-timer mutations only.
- **Verification (Stage 6)**: First "1s" landed at **+1179 ms** after click (Playwright timing capture: 0s @ 431/617/727/837/947/1064 ms, then "1s" @ 1178.6 ms). The ~179 ms overage above 1.0 s is the request round-trip latency between click and `onSuccess` firing — `resyncTick()` realigns to the moment the mutation resolves, so the first new beat lands `~RTT + 1000 ms` after click. Pre-fix worst case was ~2000 ms.
- **Constraints introduced**: none.
- **Constraints preserved**: C-15 (server is start-time authority — unchanged), C-16 (at-most-once-per-second tick cadence — preserved post-resync), C-17 (single-fanout global tick — preserved; still ONE interval, never per-card), C-18 (polling pauses during in-flight mutations — unchanged).
- **Risk register link**: N/A — pure frontend timing change. Zero backend impact (FastAPI/Mongo/`waiting_start_time` generation unchanged), zero reporting impact (`waiting_sessions.seconds` is server-computed from same-machine timestamps and continues to be the source of truth for avg/max/min/day-wise reports), zero state-machine impact (only `onSuccess` callbacks augmented; mutation payloads, optimistic CC, error paths all unchanged), zero persisted-data impact.
- **Files changed**:
  - MOD: `frontend/src/hooks/useTimerTick.js` — hoist `_intervalId` to module scope; new helpers `_tickOnce`, `_start`, `_stop`; new exported `resyncTick()`; default-export `useTimerTick()` switches to module-level start/stop (existing visibilitychange behaviour preserved).
  - MOD: `frontend/src/hooks/useTableMutations.js` — import `resyncTick` from `@/hooks/useTimerTick`; call it in `onSuccess` of `useReserveTable`, `useReassignTable`, `useReserveFromOccupied`.



### Δ-19 — Reset confirmation dialog copy trim (CR-0020)

- **Reason / customer approval**: Owner asked 2026-06-01 to remove the trailing reassurance sentence from the Reset confirmation dialog. Three copy options (A: drop, B: keep shortened "Reports remain intact", C: subdued caption) were presented inline; owner explicitly picked Option A. Approved 2026-06-01 (verbatim: "A (your ask) — drop the second sentence entirely.  approved").
- **Migration behaviour**:
  1. `AlertDialogDescription` inside the Reset confirmation modal (rendered by `LifecycleButtons.jsx` `<ResetButton>`) now reads exactly: *"All reservations and seated tables will be cleared. Dynamic tables will be removed."*
  2. Removed: *"**Reports remain intact** — waiting sessions are preserved for analytics."* (the `<strong>` wrapper and the trailing em-dash sentence both dropped).
  3. Dialog title ("Reset breakfast service?"), Cancel + Reset buttons, red colour, disabled-while-pending state, and all `data-testid` selectors (`reset-confirm-dialog`, `reset-cancel`, `reset-confirm`) are unchanged.
  4. Server-side Reset behaviour is unchanged — `useResetApp` → `POST /api/app/reset` still triggers, and `waiting_sessions` is still preserved across reset per the append-only invariant (C-06). The reassurance simply no longer appears in the UI copy.
- **Trade-off acknowledged at Stage 3**: The removed sentence was load-bearing UX reassurance for hostesses who might otherwise worry that Reset wipes historical analytics. Owner accepted this trade-off in writing.
- **Constraints introduced**: none.
- **Constraints preserved**: C-06 (waiting_sessions append-only across reset) — server behaviour unchanged.
- **Risk register link**: N/A — pure UI copy edit, single string literal.
- **Files changed**:
  - MOD: `frontend/src/components/controls/LifecycleButtons.jsx` (3-line trim inside `<AlertDialogDescription>` of `<ResetButton>`).
- **Verification (Stage 6)**: ESLint clean on the changed file. Playwright DOM scrape of the open dialog: text = `"Reset breakfast service?All reservations and seated tables will be cleared. Dynamic tables will be removed.CancelReset"` — confirmed neither "Reports remain intact" nor "preserved for analytics" remains in the DOM.



### Δ-27 — Phase J: Testing & Validation (2026-06-02)

- **Reason / customer approval**: Phase J is a roadmap milestone — automated tests to block regressions before deployment. Owner instructed "go ahead and start the phase j" on 2026-06-02.
- **Migration behaviour**:
  1. **Backend pytest suite** — 92 tests across 10 files covering all 18 API endpoints, all 7 state-machine transitions (happy path + wrong-state 409 rejection), optimistic concurrency, dynamic table lifecycle, app state management, admin CRUD, bulk categories, reports/exports (XLSX/CSV/PDF), query filters, healthz, datetime contract (C-19, C-20), and architectural invariant C-01 (service layer never imports Motor).
  2. **Frontend Vitest suite** — 88 tests across 9 files covering `formatRoomId` (13 tests), `time.js` formatters with CR-0013a floor-at-zero (13), `fmtTime` (10), `categories` color priority (9), `responsive` column counts (12), `filtering` logic with all doc-06 §9 scenarios + sort orders C-23/C-24 (11), `useAppStore` reducers (10), `useSelectionStore` (5), `sections` bucketing (4).
  3. **Playwright E2E** — 10 end-to-end journeys: startup (177 cards), pre-breakfast category tagging, start breakfast, reserve+assign lifecycle, close-requires-comment validation, clear occupied, dynamic table creation, reset confirmation, search filtering ("12" → 15 results), reports page.
  4. **CI documentation** — `docs/CI.md` with test runner configs, environment variables, coverage thresholds, pipeline stages, and CI matrix.
  5. **Test inventory** — `docs/PHASE_J_TEST_INVENTORY.md` with complete test-to-requirement traceability matrix covering all 27 constraints (C-01 through C-27).
- **Constraints validated**: C-01 (Motor import prohibition), C-06 (sessions survive reset), C-07 (version increment), C-19 (UTC offset on datetimes), C-20 (no pre-formatted display strings), C-23 (waiting sort ASC), C-24 (all-mode sort by statusPriority+extractNumber).
- **Risk register link**: N/A — test-only phase, no behavioural change.
- **Files added/changed**:
  - NEW: `backend/tests/test_state_machine.py` (24 tests)
  - NEW: `backend/tests/test_reports.py` (13 tests)
  - NEW: `backend/tests/test_app_state.py` (8 tests)
  - NEW: `backend/tests/test_admin_crud.py` (8 tests)
  - NEW: `backend/tests/test_queries.py` (8 tests)
  - NEW: `backend/tests/test_dynamic_tables.py` (6 tests)
  - NEW: `backend/tests/test_categories.py` (4 tests)
  - NEW: `backend/tests/test_architecture.py` (3 tests)
  - MOD: `backend/tests/conftest.py` (upgraded: httpx AsyncClient + DB patching fixtures)
  - NEW: `frontend/vitest.config.js`
  - NEW: `frontend/src/utils/formatRoomId.test.js` (13 tests)
  - NEW: `frontend/src/utils/time.test.js` (13 tests)
  - NEW: `frontend/src/utils/fmtTime.test.js` (10 tests)
  - NEW: `frontend/src/utils/categories.test.js` (9 tests)
  - NEW: `frontend/src/utils/responsive.test.js` (12 tests)
  - NEW: `frontend/src/utils/sections.test.js` (4 tests)
  - NEW: `frontend/src/hooks/filtering.test.js` (11 tests)
  - NEW: `frontend/src/store/useAppStore.test.js` (10 tests)
  - NEW: `frontend/src/store/useSelectionStore.test.js` (5 tests)
  - NEW: `docs/CI.md`
  - NEW: `docs/PHASE_J_TEST_INVENTORY.md`
- **Verification**: All 190 tests green. Backend: `python -m pytest tests/ -v` → 92 passed. Frontend: `npx vitest run` → 88 passed. E2E: 10/10 journeys passed.



### Δ-28 — Strip unused packages from `requirements.txt` (CR-0029)

- **Reason / customer approval**: Owner approved 2026-06-02 (verbatim: "Approved — go ahead with M1 + M2 + M3"). Originally deferred from CR-0017 (2026-06-01). `pip freeze` captured the entire Emergent pod environment (~127 packages) instead of just MyGenie's actual dependencies. The `litellm` wheel caused `pip install -r requirements.txt` to FAIL with `ResolutionImpossible` on certain pod architectures.
- **Migration behaviour**:
  1. **(M1 — Mandatory)**: Replaced 127-line `requirements.txt` with clean 35-line version containing ONLY the packages MyGenie actually imports. Removed 94 unused packages: LLM SDKs (`emergentintegrations`, `litellm`, `openai`, `google-genai`, `google-generativeai`, `tiktoken`), AWS (`boto3`, `botocore`), payments (`stripe`), auth-deferred (`bcrypt`, `passlib`, `PyJWT`), data science (`numpy`, `pandas`), dev tools (`black`, `flake8`, `mypy`), and 73 transitive deps of these.
  2. **(M2 — Mandatory)**: Added `pydantic-settings==2.14.1` explicitly (was installed as transitive dep but not pinned; imported by `core/config.py`).
  3. **(M3 — Mandatory)**: Re-ran all 92 backend tests — all pass. Backend healthz + tables endpoints verified live.
- **Zero code changes**. No `.py` file modified. No functionality impact.
- **Constraints introduced**: none.
- **Risk register link**: N/A — `requirements.txt` content only, zero code change.
- **Files changed**:
  - MOD: `backend/requirements.txt` (127 lines → 35 lines)
- **Verification (Stage 6)**: All 92 backend tests pass. `GET /api/healthz` → 200. `GET /api/tables` → 177 tables. Backend running normally post-change.
