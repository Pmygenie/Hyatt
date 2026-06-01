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
| H | Search, Filtering, Categories | ✅ COMPLETE (CR-0014, 2026-05-30) |
| H+ | Pre-breakfast filter row simplification | ✅ COMPLETE (CR-0014c, 2026-05-30) |
| **I** | **Reports & Export** | ✅ **COMPLETE (CR-0015 + CR-0015a, 2026-05-30)** |
| post-I | Brand asset (logo + favicon) | ✅ COMPLETE (CR-0016 + CR-0016a, 2026-06-01) |
| post-I | Env bootstrap fix (Δ-bootstrap + Phase-C re-seed) | ✅ COMPLETE (CR-0017, 2026-06-01) |
| post-I | UI polish (sticky panel + Emergent badge + button padding + "+" icon) | ✅ COMPLETE (CR-0018, 2026-06-01) |
| post-I | First-second timer stall fix (phase-realign on Reserve) | ✅ COMPLETE (CR-0019, 2026-06-01) |
| post-I | Reset confirmation dialog copy trim | ✅ COMPLETE (CR-0020, 2026-06-01) |
| post-I | Waiting-session analytics — report mixing | ✅ COMPLETE (CR-0021, Δ-20, 2026-06-01) |
| post-I | Waiting-session analytics — report cache invalidation | ✅ COMPLETE (CR-0022, Δ-21, 2026-06-01) |
| J | Testing & Validation | NOT STARTED |
| J-K | (see roadmap) | NOT STARTED |

**Current state** (2026-06-01): Phases A–I are CLOSED, plus eight post-I
CRs (CR-0016 through CR-0022) shipped today. **The roadmap is now
unblocked at the Stage 3 gate — no CR is currently OPEN.**

**Next phase on the roadmap**: Phase J (Testing & Validation) — still
NOT STARTED. Should be opened as its own CR (candidate CR-0023). Walk
all 7 stages per the same governance pattern used for CR-0015 (Phase I).

---

## ⚡ Next agent — read this first

**No CRs are currently OPEN at any governance stage.** Phase J
(Testing & Validation) is the next roadmap milestone. Open as a new
CR (candidate CR-0023) and walk all 7 stages.

### ✅ CLOSED — CR-0021 (Δ-20): Report layer now filters by session `type`

Owner picked **Option A** on 2026-06-01. Backend: `type:
"waiting" | "occupied" | "all"` query param added to all 4 report
endpoints (JSON + export, both tabs); default `"waiting"`. Frontend:
new `include_occupied` URL param + iOS-style toggle directly under the
date-range card. Default OFF hides `type="occupied"` rows; ON
restores the Δ-14 merged view. Legacy `type`-missing documents are
treated as `"waiting"` (defensive `$or` predicate). `useReport` query
key includes `type` so toggling refetches cleanly. `exportUrl` +
`DownloadMenu` thread the same filter so downloads match the screen.

### ✅ CLOSED — CR-0022 (Δ-21): Report cache invalidated on session-writing mutations

Owner approved the 1-line fix on 2026-06-01. `invalidateAll()` in
`frontend/src/hooks/useTableMutations.js` now invalidates `["report"]`
in addition to `["tables"]`. Prefix-match flushes every report query
regardless of tab / date range / CR-0021 `type` filter. Zero backend
change.

### Recent audit trail (most-recent first)

| CR | Status | Δ entry | What it did |
|----|--------|---------|-------------|
| **CR-0022** | ✅ CLOSED 2026-06-01 | Δ-21 | Report cache invalidation on session-writing mutations |
| **CR-0021** | ✅ CLOSED 2026-06-01 | Δ-20 | Waiting-session report `type` filter + UI toggle (Option A) |
| CR-0020 | ✅ CLOSED 2026-06-01 | Δ-19 | Reset confirmation dialog copy trim |
| CR-0019 | ✅ CLOSED 2026-06-01 | Δ-18 | First-second timer stall fix (phase-realign on Reserve) |
| CR-0018 | ✅ CLOSED 2026-06-01 | Δ-17 | UI polish: sticky panel + Emergent badge + button padding + "+" icon |
| CR-0017 | ✅ CLOSED 2026-06-01 | IF-03 | Env bootstrap — installed `openpyxl` + `reportlab`, re-ran Phase-C seed |
| CR-0016a | ✅ CLOSED 2026-06-01 | Δ-15a | Dedicated favicon asset swap |
| CR-0016 | ✅ CLOSED 2026-06-01 | Δ-15 | MyGenie logo in header + initial favicon |
| CR-0015a | ✅ CLOSED 2026-05-30 | Δ-14a | Phase I UI polish pass 1 |
| CR-0015 | ✅ CLOSED 2026-05-30 | Δ-14 | **Phase I — Reports & Export shipped** |

For full audit detail see `/app/memory/CR_LEDGER.md`, `/app/docs/CHANGELOG.md`, and `/app/memory/AGENT_HANDOFF.md`.

### Deferred follow-up (not blocking, not yet a CR)

- **Strip unused LLM deps from `requirements.txt`** (raised by CR-0017, 2026-06-01). `emergentintegrations==0.1.2` + the bundled `litellm 1.80.0` wheel cause `pip install -r requirements.txt` to fail with `ResolutionImpossible` on this pod's arch — neither package is used by MyGenie runtime. Candidate CR-0023 or later.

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
