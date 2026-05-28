# Agent Handoff — Operational Continuity

> This document tracks the current working state of the project.
> It is the PRIMARY document for agent-to-agent continuity.
> Updated at every finish checkpoint.
>
> Last updated: 2026-02 (documentation restructure)

---

## Current phase

**Phase D — Core Table Management API + Provider Pattern**
**Status**: APPROVED, NOT STARTED (documentation complete, awaiting implementation)

---

## Implementation log

| Date | Phase | What was delivered |
|------|-------|--------------------|
| 2026-01 | A | 22 architecture & migration planning documents |
| 2026-01 | B | Backend + frontend skeletons, deps, Tailwind config, health endpoints |
| 2026-01 | C | Pydantic models, repositories, idempotent seed (177 tables), 18 passing tests |
| 2026-02 | Docs | Dual-mode architecture (doc 21), CHANGELOG deltas, roadmap update, doc hierarchy restructure |

---

## Active task

None. Phase D implementation has been approved but not started.

---

## Completed work (detail)

### Phase A — Project Understanding
- 22 markdown documents analyzing the Flutter codebase
- Every business workflow, state transition, and validation rule documented
- Risk register with 20+ identified risks

### Phase B — Architecture Setup
- Backend: FastAPI skeleton, core modules, health endpoint (`GET /api/healthz`)
- Frontend: React skeleton, Zustand store, TanStack Query, Tailwind breakpoints
- All deps installed, linting configured (ruff + eslint)

### Phase C — Database Design & Seed
- Pydantic models: `TableDoc`, `WaitingSessionDoc`, `AppStateDoc`
- Repositories: `tables_repo`, `waiting_sessions_repo`, `app_state_repo`
- Seed script: 177 tables + singleton app_state, idempotent
- Schema validators + indexes on all collections
- 18 passing pytest tests

### Documentation Updates (current session)
- `/app/docs/21_dual_mode_architecture.md` — Dual-mode provider pattern
- Updated: CHANGELOG (delta-01, delta-02), roadmap (Phase D/D'), API blueprint (CRUD + bulk), schema (API-mode fields), backend architecture (provider layer)
- Documentation hierarchy standardization (this restructure)

---

## Pending work (immediate)

### Phase D — Core Table Management API
Priority: P0

1. **Provider layer**: `TableProvider` protocol + `LocalProvider` (MongoDB-direct)
2. **Service layer**: `TableService` with 7 state-machine mutators (reserve, assign, close, clear, reassign, reserve_from_occupied, add_dynamic)
3. **App state service**: get, patch, start_breakfast, reset
4. **Router layer**: REST endpoints with optimistic CC
5. **Tests**: State machine matrix + provider unit tests

Key reference docs:
- `/app/docs/21_dual_mode_architecture.md` (provider pattern)
- `/app/docs/03_table_state_machine.md` (transitions)
- `/app/docs/15_api_blueprint.md` (endpoints)
- `/app/docs/13_python_backend_architecture.md` (code structure)

### Phase D' — Bulk Table Management
Priority: P0 (after Phase D)

1. CRUD endpoints on `/api/tables`
2. CSV/XLSX bulk import endpoint
3. Deletion guard (`?force=true`)
4. Manager-only `/admin/tables` frontend page

---

## Upcoming tasks (in order)

| Priority | Phase | Task |
|----------|-------|------|
| P0 | D | Core table mutators + provider pattern |
| P0 | D' | CRUD + CSV/XLSX bulk import |
| P1 | E | Frontend foundation (Zustand, read-only grid) |
| P1 | F | Reservation & seating UI (dialogs) |
| P2 | G | Timers & state sync |
| P2 | H | Search, filtering, categories |
| P2 | I | Reports & export |
| P2 | J | Testing & validation |
| P2 | K | Deployment preparation |

---

## Blockers

None.

---

## Important warnings for next agent

1. **`TableService` must NEVER import Motor directly** — it talks to the `TableProvider` interface only. This is the dual-mode architecture contract.
2. The `tables` collection uses **`code`** (not `id`) for the human-facing label; `_id` is Mongo's `ObjectId`.
3. Use `version` (optimistic CC) on every table mutation.
4. Waiting time sessions are **append-only** and survive resets.
5. The mode tab + search query are **client-only** state — never persist.
6. The Flutter source is at `https://github.com/Pmygenie/Hyatt.git` branch `NR_section` (not in `/app/`).
7. Phase D' decisions: Option gamma (CRUD + CSV/XLSX), manager-only `/admin/tables`, NO audit logs, deletion requires `?force=true` if status != available.

---

## Files currently in focus

| File | Relevance |
|------|-----------|
| `/app/backend/models/` | Pydantic models (built in Phase C) |
| `/app/backend/repositories/` | Repository layer (built in Phase C) |
| `/app/backend/providers/` | TO BE CREATED in Phase D |
| `/app/backend/services/` | TO BE CREATED in Phase D |
| `/app/backend/routers/tables.py` | TO BE CREATED in Phase D |
| `/app/backend/routers/app_state.py` | TO BE CREATED in Phase D |

---

## 3rd party integrations

None currently. Authentication deferred.

---

## Test credentials

See `/app/memory/test_credentials.md` (empty until auth is implemented).
