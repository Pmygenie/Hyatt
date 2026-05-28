# MyGenie Hostess — PRD

> Living document. Updated at every `finish` checkpoint.

## 0. Origin

**Original problem statement (verbatim, abridged):**
"Phase 1 — Project understanding, architecture analysis & migration planning"
for the **MyGenie Hostess** Flutter restaurant table management app, to a
future stack of **React + Python + MongoDB**. The **golden rule** of the
migration: **no existing business functionality may be lost or changed
during migration**.

**Phase 1 deliverable:** documentation only — no scaffolding, no code.

## 1. User personas

| Persona | Description | Frequency | Primary needs |
|---------|-------------|-----------|---------------|
| **Hostess** | Front-of-house staff; runs breakfast service | Daily, ~3-4h per service | Reserve/Assign/Close fast; visual scan of available tables; minimal taps |
| **Restaurant manager** | Oversees service, reviews waiting-time reports | Weekly | Reports (current-date, day-wise), exports (XLSX/CSV/PDF) |
| **System admin** (future) | Seeds tables, manages users (if Option B auth chosen) | Setup + ad-hoc | Seed scripts, configuration, restore |

## 2. Core requirements (static — never changes)

1. **Feature parity** with the existing Flutter v1.0.0+1 app.
2. **Three-state table lifecycle** (Available / Reserved / Occupied) with
   the exact transitions documented in `/app/docs/03_table_state_machine.md`.
3. **Pre-breakfast multi-select category tagging** (VIP / Email / Complain).
4. **Filterable status tabs** (Not Arrived / Waiting / Seated) after breakfast
   starts.
5. **Search** across table IDs (formatted + raw), case-insensitive substring.
6. **Category filter chips** with OR logic.
7. **Dynamic (NR) tables** with custom names; auto-default `WC-<N+1>`.
8. **Mandatory comment** to Close a reserved table; preserved comments on
   occupied cards.
9. **Waiting time persistence** for analytics; preserved across resets.
10. **5-section grid** with the exact ranges (R#001-025, R#104-138, R#203-241,
    R#301-341, R#403-439); special horizontal layout for `Waiting` mode.
11. **Reports** with date-range filter (Current Date + Day Wise) + Excel
    export (matching layout & orange room cells).
12. **Responsive UI** across mobile portrait → 1920px landscape.
13. **All state persisted** (tables, breakfast flag, selected_tables,
    categories, active filter chips). Search query and mode tab are
    intentionally NOT persisted.

## 3. User-confirmed choices (Phase 1 intake)

| # | Question | Decision |
|---|----------|----------|
| 1 | Flutter source | GitHub: `Pmygenie/Hyatt.git` branch `NR_section` |
| 2 | Phase 1 deliverable | **Documentation only** |
| 3 | Auth & multi-user | **Defer** — document both options |
| 4 | Timers / real-time | **Client timers + REST polling (10s)** |
| 5 | Reporting/export | **Excel + CSV + PDF** |

## 4. Architecture (target)

- **Frontend**: React 18 (CRA) + Zustand + TanStack Query + Tailwind +
  shadcn/ui. Located at `/app/frontend`.
- **Backend**: FastAPI (Python 3.11) + Motor (async Mongo). Located at
  `/app/backend`. All endpoints prefixed `/api`.
- **Database**: MongoDB (collections: `tables`, `waiting_sessions`,
  `app_state`). DB name from `DB_NAME` env.
- **Real-time**: Client-side timers + 10s REST polling in v1. WebSocket
  broadcast planned for future phases.
- **Auth**: Deferred (Option A no-auth / Option B JWT — both documented).
- **Dual-mode table source**: Provider/Strategy pattern with `table_source`
  config flag (`"local"` | `"api"`). Phase D builds `LocalProvider`
  (direct MongoDB). Future phase adds `APIProvider` (two-way WebSocket
  sync with restaurant POS). Service layer and frontend are mode-agnostic.
  Full spec: `/app/docs/21_dual_mode_architecture.md`.

Full architecture: `/app/docs/12_react_architecture.md`,
`/app/docs/13_python_backend_architecture.md`,
`/app/docs/14_mongodb_schema.md`,
`/app/docs/21_dual_mode_architecture.md`.

## 5. What's been implemented (with dates)

| Date | Phase | Deliverable | Notes |
|------|-------|-------------|-------|
| 2026-01-XX | **A — Project Understanding** | `/app/docs/*.md` (22 documents) | Full analysis + migration plan for React + FastAPI + MongoDB stack |
|             |   | `/app/memory/PRD.md`         | This file |
| 2026-01-XX | **B — Architecture Setup** ✅ | Backend & frontend skeletons + deps + Tailwind breakpoints | See §5.1 below |
| 2026-01-XX | **C — Database Design & Seed** ✅ | Pydantic models, repositories, idempotent seed, schema validators, indexes, 18 passing tests | See §5.2 below |

### 5.1 Phase B deliverables (detail)

**Backend (`/app/backend`)**
- New folders with `__init__.py`: `core/`, `models/`, `repositories/`, `services/`, `routers/`, `exports/`, `scripts/`, `tests/`.
- `core/config.py` — `Settings` from env (no fallback defaults).
- `core/db.py` — Motor `AsyncIOMotorClient` singleton + `ping()`.
- `core/time.py` — `now_utc()` helper (timezone-aware).
- `core/errors.py` — domain error codes (per docs §15 §4).
- `routers/health.py` — `GET /api/healthz` (returns 200 if Mongo ping OK, 503 otherwise).
- `server.py` rewritten — clean FastAPI app, lifespan hooks, CORS from env, `/api` prefix, `GET /api/` discovery root.
- `ruff.toml` configured.
- Deps installed (frozen to `requirements.txt`): `pydantic-settings`, `openpyxl`, `reportlab`, `python-dateutil`, `ruff`.

**Frontend (`/app/frontend`)**
- New folders with index files: `api/`, `store/`, `hooks/`, `utils/`, `pages/`, `constants/`, `components/{layout,grid,card,dialog,reports}/`.
- `api/client.js` — axios instance using `REACT_APP_BACKEND_URL` + `/api`; `healthz()` + `apiRoot()` helpers.
- `store/useAppStore.js` — Zustand root store with `tick` slice + `backendStatus`.
- `utils/responsive.js` — port of Flutter `_getResponsiveFontSize/IconSize/Padding` + `_getCrossAxisCount` (per docs §09).
- `utils/formatRoomId.js` — port of Flutter `_formatRoomId`.
- `constants/sections.js` — the 5 hard-coded section ranges (per docs §06 §6).
- `constants/categories.js` — VIP / Email / Complain enum + colours.
- `pages/HomePage.jsx` — Phase B sanity view: hits `/api/healthz` + `/api/` and renders status.
- `App.js` rewritten — `BrowserRouter` + `QueryClientProvider` (TanStack Query defaults: 10s `refetchInterval`-ready, focus refetch, 5s stale).
- `tailwind.config.js` — custom breakpoints added (`xs 380`, `sm 600`, `md 840`, `lg 900`, `xl 1200`, `2xl 1600`, `3xl 2000`).
- Deps installed: `zustand@5`, `@tanstack/react-query@5` (axios + react-router-dom + react-hook-form + zod were already present).

**Validation (Phase B exit gates — all green)**
- ✅ `curl /api/healthz` → `200 {"status":"ok"}`
- ✅ `curl /api/` → `{"service":"mygenie-hostess","version":"0.1.0-phase-b","status":"ok"}`
- ✅ `yarn build` → compiled (99 kB JS gz, 9 kB CSS gz)
- ✅ `ruff /app/backend` → all checks pass
- ✅ `eslint /app/frontend/src` → no issues
- ✅ Browser screenshot at 1920×800 shows `backend-status=ok`, `version=0.1.0-phase-b` (verified via Playwright)
- ✅ Skeleton runs under supervisor (both `backend` and `frontend` processes online)
- ✅ No business logic introduced (per Phase B scope)

### 5.2 Phase C deliverables (detail)

**Models (`/app/backend/models/`)**
- `base.py` — `PyObjectId` (BeforeValidator), `BaseDocument` with `to_mongo`/`from_mongo`, `utc_now_factory`.
- `enums.py` — `TableStatus`, `LocationType`, `Category`, `WaitingSessionType`.
- `tables.py` — `TableDoc` with all 19 fields from docs §04, status+version, dedup-categories validator.
- `waiting_sessions.py` — `WaitingSessionDoc` (append-only ledger, `seconds ≥ 1`).
- `app_state.py` — `AppStateDoc` singleton (`_id="global"`).

**Repositories (`/app/backend/repositories/`)**
- `tables_repo.py` — `count`, `get_by_code`, `list_all`, `upsert_by_code`.
- `waiting_sessions_repo.py` — `count`, `insert`, `find_between` (optional `table_code` filter).
- `app_state_repo.py` — `get`, `ensure_default`, `patch`.

**Seed script (`scripts/seed_v1.py`)**
- Creates 3 collections with JSON-Schema validators (per docs §14).
- Creates indexes: `code_unique`, `status_sort`, `is_dynamic`, `categories_multikey`, `table_ts`, `ts`.
- Seeds the **exact 177 regular tables** (verified against Flutter source extraction).
- Seeds the singleton `app_state` with defaults.
- Re-applies validators (`collMod`) on existing collections — safe to rerun.
- Idempotent via `$setOnInsert` upserts.

**Tests (`/app/backend/tests/`) — 18 passing**
- `conftest.py` — isolated `*_phase_c_tests` DB, auto-dropped after each test.
- `test_seed.py` — 8 tests: count=177, section distribution `{0:25, 1:35, 2:39, 3:41, 4:37}`, canonical codes, singleton app_state, idempotency (re-seed inserts 0), indexes present, unique-code DuplicateKeyError, schema-validator rejects bad status.
- `test_repositories.py` — 10 tests: round-trips for tables (get/list/upsert dynamic), app_state (default/patch/idempotent), waiting_sessions (insert/range query/zero-second rejection).

**Validation (Phase C exit gates — all green)**
- ✅ `python -m scripts.seed_v1` → `tables=177  waiting_sessions=0  app_state=1`
- ✅ Re-running seed → `0 inserted, 177 already present` (idempotent)
- ✅ `pytest tests/` → **18 passed**
- ✅ ruff clean across `/app/backend`
- ✅ `GET /api/healthz` still returns 200
- ✅ Raw Mongo inspection confirms canonical doc shape: `{ _id: ObjectId, code: 'R#012', section: 0, sort_order: 12, status: 'available', version: 0, categories: [], created_at: ..., updated_at: ... }`
- ✅ No business endpoints added (Phase D scope)

## 6. Prioritized backlog

### P0 (must do before any code lands)

- [x] User approval of `/app/docs/` (approval gate)
- [x] Phase B — Architecture Setup (skeleton + deps)
- [x] Phase C — Database design & seed script
- [x] Dual-mode architecture documentation (§21)
- [ ] Phase D — Core table mutators API + Provider pattern
- [ ] Phase D' — Bulk table management (CRUD + CSV/XLSX import)
- [ ] Phase E — React foundation: read-only grid

### P1 (after read-only is parity-correct)

- [ ] Phase F — Reservation & seating workflow UI
- [ ] Phase G — Timers & state sync
- [ ] Phase H — Search, filtering, categories

### P2 (productionisation)

- [ ] Phase I — Reports & export (XLSX, CSV, PDF)
- [ ] Phase J — Testing & validation (pytest + Playwright)
- [ ] Phase K — Deployment preparation

### Future (post-v1, captured for posterity)

- Authentication (Option B JWT) — `/app/docs/17_authentication_strategy.md`
- **Mode B: API/POS two-way WebSocket sync** — `APIProvider` + POS adapter
  layer. Full spec: `/app/docs/21_dual_mode_architecture.md`
- Multi-tenant (`tenant_id` on every doc; per-tenant `app_state`)
- Soft-undo for "Reset all" (5-second toast)
- Capture waiting time when an occupied table is **Cleared** (fixes R-02)
- Configurable section ranges (move out of code into `app_state.sections`)
- User-defined categories (replaces VIP/Email/Complain enum)
- Real-time hostess hand-off (push notifications for shift change)

## 7. Risks (top 5 — see full register in `/app/docs/11_migration_risks.md`)

1. **R-01** Waiting sessions split across two key prefixes (existing Flutter
   bug). Migration fixes by unifying into `waiting_sessions` with a `type`
   discriminator.
2. **R-03** Multi-device race conditions (new in migration). Mitigated via
   optimistic concurrency control (`version` + `409`).
3. **R-06** Naïve React port → re-render storm. Mitigated by Zustand
   selectors + single `tick` slice.
4. **R-16** 800-line dialog widget. Mitigated by splitting into 6 leaf
   components.
5. **R-19** `_TableDialog` works on a **copy** of the table. React must
   open with a snapshot, not a live binding.

## 8. Acceptance criteria for the migration as a whole

A hostess running both the Flutter app and the React app **side by side**
should not be able to identify a difference in:

- Visible cards at any responsive size
- Workflow outcomes (every Reserve/Assign/Close/Clear behaves identically)
- Persisted state across restarts
- Report numbers (avg / max / min / counts)
- Excel output (column widths, gaps, orange cells, formatting)

Any deviation is a bug to be fixed before sign-off, or a deliberate Δ
logged in `/app/docs/CHANGELOG.md`.

## 9. Next action items (immediate)

1. **Phase D kickoff** — Implement provider pattern + core table mutators.
2. **Phase D' kickoff** — CRUD + CSV/XLSX bulk import + `/admin/tables` page.
3. **Phase E kickoff** — Frontend foundation (read-only grid).

---

> **Memory hints for future AI agents**
>
> - All architecture decisions live under `/app/docs/`. Read `README.md`
>   there before doing anything.
> - **Dual-mode architecture**: Read `/app/docs/21_dual_mode_architecture.md`
>   before touching the provider or service layer.
> - The Flutter source is **not** in `/app/`; it's at
>   `https://github.com/Pmygenie/Hyatt.git` branch `NR_section`.
> - The `tables` collection uses **`code`** (not `id`) for the human-facing
>   label; `_id` is Mongo's `ObjectId`.
> - Use `version` (optimistic CC) on every table mutation.
> - Waiting time sessions are append-only and survive resets.
> - The mode tab + search query are **client-only** state — never persist.
> - `TableService` must **never** import Motor directly — it talks to the
>   `TableProvider` interface only.
