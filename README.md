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
| A | Project Understanding & Docs | ✅ COMPLETE |
| B | Architecture Setup | ✅ COMPLETE |
| C | Database Design & Seed | ✅ COMPLETE |
| D | Core Table Management API | ✅ COMPLETE |
| D' | Bulk Table Management | ✅ COMPLETE |
| E | Frontend Foundation | ✅ COMPLETE |
| F | Reservation & Seating Workflow (UI) | ✅ COMPLETE (+ CR-0011 + CR-0012 polish) |
| G | Timers & State Sync | ✅ COMPLETE (CR-0010 + CR-0013 + CR-0013a, 2026-05-30) |
| **H** | **Search, Filtering, Categories** | ✅ **COMPLETE (CR-0014, 2026-05-30)** |
| H+ | Pre-breakfast filter row simplification | ✅ COMPLETE (CR-0014c, 2026-05-30) |
| **I** | **Reports & Export** | ✅ **COMPLETE (CR-0015, 2026-05-30)** |
| J | Testing & Validation | NOT STARTED |
| J-K | (see roadmap) | NOT STARTED |

**Current state**: Phases A–H complete plus three Phase H sub-polish CRs
(CR-0014a/b/c). Hostess can run the full breakfast service end-to-end
with live timers, two-tab sync, search, status mode tabs, category
filtering, and a clean pre-breakfast AppBar that hides filter controls
while keeping search available for category tagging.
**Next phase: Phase I — Reports & Export.**

---

## ⚡ Next agent — read this first

Phases A–H are **CLOSED**. The next change request waiting for action
is **Phase I (Reports & Export)**. Phase I has not yet been opened as
a CR; the next agent should:

1. Read `/app/memory/PRD.md` §6 P1 backlog for Phase I scope.
2. Read `/app/docs/08_reporting_export.md` (the parity spec) +
   `/app/docs/18_phased_migration_roadmap.md` §"Phase I".
3. Open a new CR row (`CR-0015`) in `/app/memory/CR_LEDGER.md` with
   Stage 1 intake; produce a Stage 2 discovery doc at
   `/app/docs/discovery/phase_i_discovery.md`.
4. Follow the 7-stage CR flow — same governance pattern that Phases
   G and H ran through.

For Phase H's audit trail, see:
- `/app/memory/CR_LEDGER.md` rows **CR-0014**, **CR-0014a**, **CR-0014b**, **CR-0014c** (all CLOSED)
- `/app/docs/discovery/phase_h_discovery.md` (LOCKED)
- `/app/docs/discovery/cr_0014c_discovery.md` (LOCKED)
- `/app/docs/plans/phase_h_plan.md` (LOCKED)
- `/app/docs/plans/cr_0014c_plan.md` (LOCKED)
- `/app/docs/CHANGELOG.md` **Δ-13, Δ-13a, Δ-13b, Δ-13c**
- `/app/docs/CONSTRAINTS.md` **C-21 → C-25**

---

## Agent onboarding flow

A new AI agent entering this repository MUST read documents in this order:

```
STEP 1 -> /app/README.md                              (this file — project overview)
STEP 2 -> /app/memory/PRD.md                          (product baseline — what to build)
STEP 3 -> /app/memory/AGENT_HANDOFF.md                (operational state — where we stopped)
STEP 4 -> /app/memory/CR_LEDGER.md                    (every CR with owner + approval status)
STEP 5 -> /app/memory/UNKNOWNS.md                     (open questions awaiting decisions)
STEP 6 -> /app/docs/SOURCE_OF_TRUTH.md                (document responsibilities + 7-stage CR flow)
STEP 7 -> /app/docs/CONSTRAINTS.md                    (runtime invariants the code MUST respect)
STEP 8 -> /app/docs/discovery/                        (per-phase Stage 2 D&A artefacts)
STEP 9 -> /app/docs/plans/                            (per-phase Stage 4 implementation plans)
STEP 10 -> /app/docs/CHANGELOG.md                     (every approved Δ + IF entry)
STEP 11 -> /app/docs/18_phased_migration_roadmap.md   (phase-by-phase migration plan)
STEP 12 -> Phase-specific docs as needed (see /app/docs/README.md)
```

**After Step 3 + 4**, the agent knows exactly what's blocked and on whom.
**Steps 5–9** are the governance & decision trail.
**Steps 10–12** provide the technical depth needed for implementation.

### The 7-stage CR governance flow (mandatory)

Every change — feature, bug, deviation, docs — walks all 7 stages:

```
1. Intake & Clarification        2. Discovery & Analysis
3. Decision & Spec Freeze        4. Planning (gated on Stage 3 owner approval)
5. Implementation                6. QA (4 bars required: lint + pytest + frontend unit + Playwright E2E)
7. Handoff / Closure
```

Full definition: `/app/docs/SOURCE_OF_TRUTH.md` § CR governance flow.

---

## Repository structure

```
/app/
|-- README.md                    <- YOU ARE HERE (repository entrypoint)
|-- memory/
|   |-- PRD.md                   <- Product baseline (stable, long-term)
|   |-- AGENT_HANDOFF.md         <- Operational continuity (evolves frequently)
|   |-- CR_LEDGER.md             <- Every CR: owner, approval, status, comments
|   |-- UNKNOWNS.md              <- Open questions awaiting Stage 3 decisions
|   |-- test_credentials.md      <- Test account credentials (none today)
|-- docs/
|   |-- README.md                <- Documentation index & navigation
|   |-- SOURCE_OF_TRUTH.md       <- Document responsibilities + 7-stage CR flow
|   |-- CHANGELOG.md             <- Approved behavioral changes (Δ + IF entries)
|   |-- CONSTRAINTS.md           <- Runtime invariants (C-NN entries)
|   |-- discovery/               <- Per-phase Stage 2 D&A artefacts
|   |-- plans/                   <- Per-phase Stage 4 implementation plans
|   |-- 00-11: Analysis docs     <- Flutter analysis & migration planning
|   |-- 12-17: Architecture docs <- System design & technical decisions
|   |-- 18: Migration roadmap    <- Phase plan & execution strategy
|   |-- 19-20: Testing & mapping <- Testing strategy & component mapping
|   |-- 21: Dual-mode arch       <- Local + API/POS provider pattern
|   |-- 22: Card design spec     <- Card layout, colors, category coding
|   |-- 23: Phase F dialog spec  <- TableDialog + click routing + optimistic CC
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
