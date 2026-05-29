# MyGenie Hostess — Repository Entrypoint

> **Migration**: Flutter (local-only) -> React + FastAPI + MongoDB (full-stack web)
> **Golden rule**: No existing business functionality may be lost during migration.

---

## What is this project?

A restaurant **hostess / front-of-house** table management system used to
manage table availability, reservations, and seating during service. Originally
built as a Flutter app with local storage, being migrated to a modern
full-stack web application.

**Source stack**: Flutter + SharedPreferences (single-device, offline)
**Target stack**: React 18 + FastAPI + MongoDB (multi-device, server-persisted)

---

## Current migration status

| Phase | Name | Status |
|-------|------|--------|
| A | Project Understanding & Docs | COMPLETE |
| B | Architecture Setup | COMPLETE |
| C | Database Design & Seed | COMPLETE |
| D | Core Table Management API | COMPLETE |
| D' | Bulk Table Management | COMPLETE |
| E | Frontend Foundation | COMPLETE |
| F | Reservation & Seating Workflow (UI) | COMPLETE |
| G | Timers & State Sync | NOT STARTED |
| H | Search, Filtering, Categories | NOT STARTED |
| I-K | (see roadmap) | NOT STARTED |

**Current state**: Phases A–F complete. Backend + DB + grid + dialogs +
mutations + lifecycle controls are all live and functional. Hostess can
run a full breakfast service in the React app. Phase G (timers + 10s
polling) is next.

---

## Agent onboarding flow

A new AI agent entering this repository MUST read documents in this order:

```
STEP 1 -> /app/README.md                              (this file — project overview)
STEP 2 -> /app/memory/PRD.md                           (product baseline — what to build)
STEP 3 -> /app/memory/AGENT_HANDOFF.md                 (operational state — where we stopped)
STEP 4 -> /app/docs/SOURCE_OF_TRUTH.md                 (document responsibilities — what lives where)
STEP 5 -> /app/docs/21_dual_mode_architecture.md       (key architecture decision)
STEP 6 -> /app/docs/18_phased_migration_roadmap.md     (phase plan — what to do next)
STEP 7 -> Phase-specific docs as needed (see /app/docs/README.md)
```

**After Step 3**, the agent knows exactly what to do next.
**Steps 4-7** provide the technical depth needed for implementation.

---

## Repository structure

```
/app/
|-- README.md                    <- YOU ARE HERE (repository entrypoint)
|-- memory/
|   |-- PRD.md                   <- Product baseline (stable, long-term)
|   |-- AGENT_HANDOFF.md         <- Operational continuity (evolves frequently)
|   |-- test_credentials.md      <- Test account credentials
|-- docs/
|   |-- README.md                <- Documentation index & navigation
|   |-- SOURCE_OF_TRUTH.md       <- Document responsibilities & ownership
|   |-- CHANGELOG.md             <- Approved behavioral changes (delta log)
|   |-- 00-11: Analysis docs     <- Flutter analysis & migration planning
|   |-- 12-17: Architecture docs <- System design & technical decisions
|   |-- 18: Migration roadmap    <- Phase plan & execution strategy
|   |-- 19-20: Testing & mapping <- Testing strategy & component mapping
|   |-- 21: Dual-mode arch       <- Local + API/POS provider pattern
|-- backend/                     <- FastAPI + Motor + MongoDB
|-- frontend/                    <- React 18 + Zustand + TanStack Query
```

---

## Key technical decisions

| Decision | Choice | Reference |
|----------|--------|-----------|
| Table source mode | Dual-mode: Local (now) + API/POS WebSocket (future) | `/app/docs/21_dual_mode_architecture.md` |
| State machine | 3 states, 7 transitions, optimistic CC | `/app/docs/03_table_state_machine.md` |
| Auth | Deferred (no-auth default, JWT designed) | `/app/docs/17_authentication_strategy.md` |
| Real-time | Client timers + 10s REST polling (v1) | `/app/docs/16_realtime_timer_strategy.md` |
| Bulk table mgmt | CRUD + CSV/XLSX import, manager-only | `CHANGELOG.md` delta-02 |

---

## Quick links

| If you want to... | Read |
|-------------------|------|
| Understand the product | `/app/memory/PRD.md` |
| Know where we stopped | `/app/memory/AGENT_HANDOFF.md` |
| See open questions | `/app/memory/UNKNOWNS.md` |
| See every CR with owner + approval | `/app/memory/CR_LEDGER.md` |
| See runtime invariants | `/app/docs/CONSTRAINTS.md` |
| See per-phase discovery (Stage 2) | `/app/docs/discovery/` |
| See per-phase plans (Stage 4) | `/app/docs/plans/` |
| See all API endpoints | `/app/docs/15_api_blueprint.md` |
| See the DB schema | `/app/docs/14_mongodb_schema.md` |
| See the migration phases | `/app/docs/18_phased_migration_roadmap.md` |
| Understand dual-mode arch | `/app/docs/21_dual_mode_architecture.md` |
| See all approved changes | `/app/docs/CHANGELOG.md` |
| Understand the CR flow | `/app/docs/SOURCE_OF_TRUTH.md` (§ CR governance flow) |
| Navigate all docs | `/app/docs/README.md` |
