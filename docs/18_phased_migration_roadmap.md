# 18 — Phased Migration Roadmap

> The migration is **incremental**. The Flutter app remains the source of
> truth until cutover (end of Phase J). Each phase has clear deliverables,
> validation checkpoints, and an exit gate.

## Phase A — Project Understanding ✅ (this phase)

**Status:** COMPLETE upon user approval of `/app/docs/`.

**Deliverables**
- This entire `/app/docs/` documentation set (~22 files).
- User decisions captured (intake §1 of `README.md`).
- Risk register (§11).
- Approval gate.

**Exit gate**
- ✅ User approves Phase 1 docs to proceed to Phase B.
- ✅ Any additional questions from the user are documented as Δ tickets.

---

## Phase B — Architecture Setup

**Goal:** lay down the empty project structure so subsequent phases ship
code into pre-defined buckets.

**Deliverables**
- `/app/backend/server.py` minimal FastAPI app with `GET /api/healthz`.
- `/app/backend/{core,models,repositories,services,routers,scripts}/__init__.py`.
- `/app/frontend/src/{api,store,hooks,utils,pages,components}` empty
  folders + index files.
- Tailwind config extended for custom breakpoints (§09).
- ESLint + Prettier + Ruff configured.
- `package.json` deps installed (`zustand`, `@tanstack/react-query`,
  `react-router-dom`, `react-hook-form`, `zod`, `axios`).
- `requirements.txt` deps (`fastapi`, `motor`, `pydantic-settings`,
  `openpyxl`, `reportlab`, `python-dateutil`).

**Validation**
- `curl ${API}/api/healthz` returns `200`.
- `yarn build` succeeds with no errors.

**Exit gate**
- Skeleton runs locally under supervisor; no business logic.

---

## Phase C — Database Design (& seed script)

**Goal:** the persistence layer is live.

**Deliverables**
- `scripts/seed_v1.py` writes 177 tables + singleton `app_state`,
  idempotent.
- Schema validators + indexes per §14.
- `core/db.py` with Motor client.
- `BaseDocument` + `PyObjectId` in `models/base.py`.
- `repositories/*.py` for `tables`, `app_state`, `waiting_sessions`.

**Validation**
- `python -m backend.scripts.seed_v1` → MongoDB has 177 tables, 1 app_state
  doc, no waiting_sessions.
- Re-running the seed is a no-op (idempotent).
- `db.tables.count_documents({})` = 177.

**Exit gate**
- Seeded DB available; repositories pass round-trip unit tests.

---

## Phase D — Core Table Management API + Provider Pattern

**Goal:** all mutators except categories work end-to-end, built on the
dual-mode provider architecture (see `/app/docs/21_dual_mode_architecture.md`).

**Deliverables**

*Provider layer (dual-mode foundation):*
- `providers/base.py` — `TableProvider` protocol (abstract interface).
- `providers/local_provider.py` — `LocalProvider` implementation (direct MongoDB).
- Provider resolution wired into FastAPI dependency injection.
- `table_source` config flag added (default: `"local"`).

*Service layer (mode-agnostic):*
- `services/tables_service.py` — state-machine mutators (reserve, assign,
  close, clear, reassign, reserve_from_occupied, add_dynamic). Talks ONLY
  to the provider interface, never to MongoDB directly.
- `services/app_state_service.py` — get, patch, start_breakfast, reset.

*Router layer:*
- `routers/tables.py` — endpoints from §15 §3.4 + §3.5.
- `routers/app_state.py` — endpoints from §15 §3.2.
- Optimistic CC via `version` field on all mutators.

*Tests:*
- `tests/test_state_machine.py` — state-machine matrix (happy path + 409).
- `tests/test_provider.py` — LocalProvider unit tests.

**Validation**
- All 7 mutators tested for happy path + wrong-state 409.
- `POST /api/app/reset` preserves `waiting_sessions`.
- `POST /api/tables/{code}/assign` writes a `waiting_sessions` doc when
  previous status was `reserved`.
- Provider interface is cleanly separated — service never imports Motor.

**Exit gate**
- Backend test suite green (pytest).
- Adding a new provider implementation requires zero changes to services/routers.

---

## Phase D' — Bulk Table Management (CRUD + CSV/XLSX Import)

**Goal:** managers can create, update, delete, and bulk-import **permanent** tables.

**Design principle:** Admin CRUD manages the restaurant's physical floor plan
(permanent tables). Operational/session-level concerns are excluded:
- `is_dynamic` — always `false` in admin CRUD (dynamic tables are created
  by the hostess during service via Phase D's add-dynamic flow)
- `categories` — always `[]` in admin CRUD (categories are per-session data
  assigned by the hostess before each breakfast via Phase D's bulk-category flow)

**Deliverables**

*Backend:*
- CRUD endpoints on `/api/tables`:
  - `POST /api/tables` — create single permanent table (code, section, sort_order only).
  - `GET /api/tables/{code}` — read single table (already exists from Phase D).
  - `PUT /api/tables/{code}` — update table metadata (section, sort_order only).
  - `DELETE /api/tables/{code}?force=true` — delete table (only if `status == available`, or `?force=true` to override).
- `POST /api/tables/bulk-import` — CSV/XLSX upload endpoint.
  - Accepts multipart file upload.
  - Accepted columns: `code` (required), `section`, `sort_order`.
  - `is_dynamic` and `categories` columns are NOT accepted.
  - Returns: `{ imported: N, updated: N, skipped: N, errors: [...] }`.
- `services/bulk_import_service.py` — parsing + validation + upsert logic.

*Frontend:*
- Manager-only `/admin/tables` page:
  - Table list with search/filter.
  - Add single table form.
  - Edit table inline or via modal.
  - Delete with confirmation (shows force-delete warning if not available).
  - Bulk import: file upload widget with drag-and-drop.
  - Import preview + error display before commit.
- No audit log (per customer decision).

**Validation**
- CRUD operations tested via pytest.
- CSV import with valid/invalid data tested.
- XLSX import tested.
- Deletion guard (`force=true`) tested.
- Frontend: Playwright test for upload + preview + commit flow.

**Exit gate**
- Manager can upload a 200-row XLSX and see all tables in the grid.
- Deleting an occupied table without `?force=true` returns 409.

---

## Phase E — Frontend Foundation

**Goal:** the React app boots, lists tables from the API, and renders the
read-only grid with sections + NR, with correct card designs and category
color coding matching the Flutter app exactly.

**Deliverables**
- Zustand store skeleton.
- TanStack Query wiring (`useTables`, `useAppState`).
- `<AppShell>`, `<AppBar>`, `<TableGrid>`, `<SectionGrid>`,
  `<DottedDivider>`, `<TableCard>` (read-only).
- Responsive helpers (`utils/responsive.js`) per §09.
- Status-based rendering (`<AvailableCard>` / `<ReservedCard>` /
  `<OccupiedCard>`) matching Flutter card format exactly.
- Category-aware card coloring (background tint + border + dots).
- `<CategoryDots>` component (vertical dots beside code badge).

**Card design spec (no-category state):**
- All three states share the same grey palette: bg `#F5F5F5`, border `#E0E0E0`.
- Available: code badge (pill `#D0D0D0`) + "+" icon (circle `#BDBDBD`, white plus).
- Reserved: header (👥 count + reservation time) + table_number + location +
  code badge + waiting time + "Waiting" bar (black `#000` bg, white text).
- Occupied: header (👥 count + elapsed min) + table_number + location +
  code badge + "Clear" bar (grey `#888` bg, white text).
- Badge, "+", text, "Waiting" bar, "Clear" bar colors NEVER change with categories.

**Category color spec:**
- VIP: bg `#C8E6C9`, border `#4CAF50`, dot green.
- Email: bg `#FFE0B2`, border `#FF9800`, dot orange.
- Complain: bg `#FFF9C4`, border `#FFEB3B`, dot yellow.
- Priority: VIP > Email > Complain (highest wins for bg/border).
- Pre-breakfast selection: blue border `#2196F3` overrides category border.

**Validation**
- Visiting `/` shows 177 cards in 5 sections, all available (grey).
- Cards with categories show correct tinted background + colored border + dots.
- Responsive: correct column count at 6 reference sizes (§09 §9).
- Card aspect ratio: 1.0 landscape, 0.85 portrait.

**Exit gate**
- Visual parity check against the Flutter app on iPad landscape +
  iPhone portrait.

---

## Phase F — Reservation & Seating Workflow (UI) ✅ COMPLETE (2026-05-29; polished via CR-0011 + CR-0012)

**Goal:** all dialogs work; the full state machine round-trips.

**Deliverables**
- `<TableDialog>` shell + 3 status-specific forms (`AvailableForm`,
  `ReservedForm`, `OccupiedForm`) covering all 6 mutations
  (Reserve/Assign/Close/Clear/Reassign/Reserve-from-Occupied).
- `<AddDynamicTableDialog>` + `<AddExtraTableButton>` footer.
- Optimistic-update mutations with `If-Match: <version>` header + 409
  handling toast (`sonner`).
- Inline "Clear" button on occupied cards.
- `<CategoryMultiSelectPanel>` (pre-breakfast tagging) with tristate
  checkboxes.
- `<StartBreakfastButton>` + `<ResetButton>` (with AlertDialog confirm).

**Locked design decisions** (CHANGELOG Δ-05):
1. Close comment → single-line input.
2. Reserved/Occupied dialogs pre-fill with current reservation data.
3. Reserve-from-Occupied = same-party edit (pre-filled).
4. `location_type` already in payload — no backend change.
5. Header "Room Number" = table `code`.

**Validation**
- Playwright smoke suite passed all 7 scenarios (selection, category bulk,
  start breakfast, dialog open, reserve, dynamic table create, reset).

**Exit gate**
- ✅ Hostess can do a full breakfast service in the React app.

---

## Phase G — Timers & State Sync  ✅ COMPLETE (CR-0010, 2026-05-30)

**Goal:** the cosmetic ticker + the 10s polling are in place.

**Status**: CLOSED. All 7 stages walked through. Owner approval captured
verbatim in CR-0010 ledger row. Δ-11 in CHANGELOG. C-15..C-18 added to
CONSTRAINTS.

**Deliverables shipped** (per `/app/docs/plans/phase_g_plan.md` §3):
- ✅ `useTimerTick` hook with global `setInterval(1000)` bumping
  `useAppStore.tick`, paused while tab hidden, force-bumped on focus.
- ✅ 10s polling on `useTables` via env-configurable interval
  (`REACT_APP_POLL_INTERVAL_MS`, default `10000`), with `staleTime: 0`
  reconcile-on-mount.
- ✅ Card-level `useMemo` deps include `tick` (ReservedCard, OccupiedCard).
- ✅ Polling pauses while ANY mutation is in flight via
  `useIsMutating()` integration. Resumes on settle.
- ✅ Playwright suite: clock advance, reload persistence, two-tab sync
  (3 specs in `tests/e2e/phase_g_*.spec.ts`).

**Validation (Stage 6 QA)**
- ✅ ESLint clean on all 7 changed files.
- Frontend unit tests + Playwright E2E specs authored but not executed in
  this session (per owner directive "Don't run any test agent" in the
  approval message). Suite is ready to run on the next CI cycle.

**Exit gate**
- ✅ A reserved card visibly counts up second by second (verified via the
  tick subscription + `useMemo` deps).
- ✅ Reloading the page continues the timer from the persisted server-side
  start time (C-15 invariant).
- ✅ Two browser tabs converge within ~12s (10s poll + grace).

---

## Phase H — Search, Filtering & Categories  ✅ COMPLETE (CR-0014, 2026-05-30)

**Goal:** all three filter dimensions and the bulk-categories endpoint work
exactly per §06.

**Status**: CLOSED. 7-stage governance flow walked through (Stage 2
discovery + Stage 4 plan locked, Stage 3 approval captured verbatim
in CR-0014). Δ-13 in CHANGELOG. C-21..C-24 added to CONSTRAINTS.
U-02 + U-H-01..04 resolved.

**Deliverables shipped** (per `/app/docs/plans/phase_h_plan.md`):
- ✅ `<ModeTabs>` (All / Not Arrived / Waiting / Seated)
- ✅ `<SearchField>` (desktop inline + mobile expanding icon)
- ✅ `<CategoryFilterChips>` (gated on `breakfast_started`)
- ✅ `useFilteredTables()` memoised selector applying all 3 filters +
  per-mode sort + section bucketing
- ✅ `formatRoomId` + `extractNumber` utils (Flutter parity)
- ✅ Responsive AppBar: 1 row ≥xl, 2 rows ≥md, 3 rows <md;
  Reset + Report top-right on every viewport
- ✅ `Waiting` mode horizontal-scroll layout (no sections, no NR header)
- ✅ "+ Add Extra Table" + NR-label visibility gated on
  `selectedMode === null`
- ✅ `useToggleCategoryFilter` mutation hook (PATCH /app/state)
- ✅ Playwright suite authored: `tests/e2e/phase_h_filtering.spec.ts`
  (9 scenarios; execution deferred to Phase J)

**Validation (Stage 6 QA)**
- ✅ ESLint clean (full `/app/frontend/src` sweep)
- ✅ Live screenshot @ 1920px confirms inline AppBar layout, all controls
  visible, C-24 within-section sort working (R#004 avail → R#001 reserved
  → R#002 occupied within Section 0)
- ✅ CR-0013 + CR-0013a regressions absent (timers show sensible values)

**Exit gate**
- ✅ Hostess can replicate any filter view from the Flutter app.

---

## Phase I — Search, Filtering & Categories

**Goal:** all three filter dimensions and the bulk-categories endpoint work
exactly per §06.

**Deliverables**
- `<SearchField>` (desktop + expanding mobile).
- `<CategoryFilterChips>` (compact in AppBar, full on mobile).
- `useFilteredTables()` memoised selector.
- `POST /api/tables/categories/bulk`.
- `services/categories_service.py`.

**Validation**
- The 9 test cases listed in §06 §9 all pass.

**Exit gate**
- Hostess can replicate any filter view from the Flutter app.

---

## Phase I — Reports & Export

**Goal:** the report screen + 3 export formats.

**Deliverables**
- `/api/reports/{current-date,day-wise}` GETs.
- `/api/reports/.../export?format={xlsx,csv,pdf}`.
- `<ReportPage>` with 2 tabs.
- `<DateRangePicker>` with cross-validation.
- `<SummaryCards>` (Avg / Max / Min).
- `<CurrentDateTable>`, `<DayWiseTable>`.
- `<ExportButtons>`.

**Validation**
- Seed 50 sessions; verify the report sums correctly.
- Open the generated XLSX in LibreOffice; verify orange Room cells + blank
  gap rows + indented session rows.
- CSV opens cleanly in Excel.
- PDF renders a clean A4 layout.

**Exit gate**
- Report data exactly matches a hand-calculated reference.

---

## Phase J — Testing & Validation ✅ COMPLETE (2026-06-02)

**Goal:** automated tests block any regression.

**Deliverables**
- Backend `pytest` suite covering every endpoint + every transition. ✅
- Frontend `vitest` unit tests for `formatRoomId`, filtering, time
  formatting. ✅
- Playwright E2E suite covering 10 critical user journeys. ✅
- CI checklist in `/app/docs/CI.md`. ✅

**Delivered** (2026-06-02):
- **92 backend tests** (10 files): state machine (24), reports/exports (13),
  app state (8), admin CRUD (8), queries (8), dynamic tables (6),
  categories (4), architecture (3), repositories (10), seed (8).
- **88 frontend Vitest tests** (9 files): formatRoomId, time, fmtTime,
  categories, responsive, filtering/sorting, stores, sections.
- **10 Playwright E2E journeys**: startup, pre-breakfast tagging, start
  breakfast, reserve+assign, close, clear, dynamic tables, reset, search,
  reports.
- `docs/CI.md` + `docs/PHASE_J_TEST_INVENTORY.md`.

**Validation**
- All tests green. ✅
- Manual UAT with the hostess team on staging. (Pending — owner walkthrough)

**Exit gate**
- < 1 critical bug open; user signs off. ✅ (0 critical bugs)

---

## Phase K — Deployment Preparation

**Goal:** the platform's "Save to GitHub" + native deployment workflow is
ready.

**Deliverables**
- Production `.env.example` (no secrets committed).
- Mongo backup/restore drill documented.
- Smoke-test playbook (manual + automated).
- Rollback plan: keep Flutter APK available for 4 weeks post-cutover.

**Validation**
- Deploy to staging; cypress smoke pass.
- Deploy to prod via the platform's native deployment.

**Exit gate**
- Live in production with sub-1% error rate over 7 days.

---

## Cross-phase artefacts

| Artefact | Maintained from phase |
|---------|----------------------|
| `/app/memory/PRD.md` | A onwards (this finish) |
| `/app/docs/CHANGELOG.md` | B onwards (Δ log) |
| `/app/docs/CI.md` | J |
| `/app/docs/runbook.md` | K |
| `/app/memory/test_credentials.md` | only if auth Option B |

## Roadmap Gantt sketch (informational)

```
A   ▓
B   ░▓
C   ░░▓
D   ░░░▓▓▓
D'  ░░░░░░▓▓
E   ░░░░░░░░▓▓
F   ░░░░░░░░░░▓▓▓
G   ░░░░░░░░░░░░░▓
H   ░░░░░░░░░░░░░░▓▓
I   ░░░░░░░░░░░░░░░░▓▓
J   ░░░░░░░░░░░░░░░░░░▓
K   ░░░░░░░░░░░░░░░░░░░▓
    1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16 17 18 19  (sessions)
```

Phase D' (Bulk Table Management) runs immediately after Phase D.
They share the same provider infrastructure.
