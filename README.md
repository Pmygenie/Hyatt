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
| **G** | **Timers & State Sync** | 🟡 **BLOCKED — Stage 3 owner approval pending** |
| H | Search, Filtering, Categories | NOT STARTED |
| I-K | (see roadmap) | NOT STARTED |

**Current state**: Phases A–F complete, polished via CR-0011 (8 issues) and
CR-0012 (4 issues + 2 latent), verified at 768/1280/1920 viewports.
Hostess can run a full breakfast service end-to-end. **Phase G is
ready to start but parked at the Stage 3 owner-approval gate.**

---

## ⚡ Next agent — read this first

The next change-request waiting for action is **CR-0010 (Phase G)**. It
is **blocked at the Stage 3 → Stage 4 approval gate** (governance rule
Q2a: mandatory owner sign-off via `ask_human`).

To unblock:

1. Read `/app/memory/CR_LEDGER.md` row for **CR-0010**.
2. Read `/app/docs/discovery/phase_g_discovery.md` (Stage 2 outputs:
   10 facts, 6 unknowns, 4 proposed constraints, 3 risks).
3. Read `/app/docs/plans/phase_g_plan.md` (Stage 4 plan in DRAFT — has
   5 slices ready).
4. Call `ask_human` with the **6 Phase G locked decisions** for approval
   (the exact prompt is at the bottom of `phase_g_plan.md` §"Stage 3 owner
   approval — REQUIRED before this plan locks").
5. Capture the response verbatim in CR-0010's `Approval comments`
   field in `CR_LEDGER.md`.
6. Append `Δ-11 — Phase G timer & polling strategy` to
   `/app/docs/CHANGELOG.md` (a `Δ-08` placeholder is referenced in the
   plan; renumber to the next free index — currently **Δ-11** since
   Δ-09 and Δ-10 are taken by CR-0011/CR-0012).
7. Graduate the plan doc from DRAFT to LOCKED.
8. Execute the 5 slices.
9. Stage 6 QA: lint + pytest + frontend unit + Playwright E2E
   (`docs/16_realtime_timer_strategy.md` §8 has the 3 mandatory scenarios).
10. Stage 7 closure: update `AGENT_HANDOFF.md`, `PRD.md`, this file,
    `docs/18`, and close CR-0010 in `CR_LEDGER.md`.

**Do not** start Phase G implementation without completing step 4 first.
Skipping the approval gate is itself a CR that needs its own ledger row.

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
