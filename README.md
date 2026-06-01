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
| **post-I** | **Waiting-session analytics — report mixing** | 🟡 **OPEN — Stage 2 done, awaiting Stage 3 owner approval (CR-0021)** |
| **post-I** | **Waiting-session analytics — report cache invalidation** | 🟡 **OPEN — Stage 2 done, awaiting Stage 3 owner approval (CR-0022)** |
| J | Testing & Validation | NOT STARTED |
| J-K | (see roadmap) | NOT STARTED |

**Current state** (2026-06-01): Phases A–I are CLOSED, plus six post-I
CRs (CR-0016 through CR-0020) shipped today. **Two waiting-session
analytics CRs are OPEN at the Stage 3 gate (CR-0021 + CR-0022).** Both
have completed Stage 2 root-cause analysis; neither has been
implemented; both need owner approval before any code change.

**Next phase on the roadmap**: Phase J (Testing & Validation) — still
NOT STARTED. Should be opened as its own CR (candidate CR-0023) after
CR-0021 and CR-0022 are closed.

---

## ⚡ Next agent — read this first

**Two CRs are currently open at the Stage 3 gate and block any new
work**. Do not start Phase J or any other change until you have walked
both through Stages 3 → 4 → 5 → 6 → 7 of the governance flow.

### 🟡 OPEN — CR-0021: Reassign / Reserve-from-Occupied write `type="occupied"` sessions that the report UI cannot visually distinguish from customer-wait sessions

| What | Where |
|---|---|
| Reproduction trace | `/app/memory/CR_LEDGER.md` § CR-0021 ("Owner comments") |
| Root cause (Stage 2) | `backend/services/tables_service.py` writes `type="occupied"` rows in `reassign()` (lines 266-277) and `reserve_from_occupied()` (lines 322-333). `backend/services/reports_service.py` pulls all sessions regardless of `type` (lines 31-57). Frontend report components in `frontend/src/components/report/` don't reference `type` — both kinds are aggregated into the same per-room `n`/`avg`/`max`/`min`. |
| Flutter parity context | `docs/03_table_state_machine.md` line 73 (Occupied→Occupied IS supposed to save a session) + `docs/14_mongodb_schema.md` lines 113, 227–228, 239–241 (the `type` discriminator exists *exactly* to unify the two Flutter SP keys — `waiting_time_<code>` and `waitingtime_<code>`). |
| Stage 3 gate | **PENDING owner sign-off — three options A / B / C presented inline; owner has not yet picked.** |
| Three options offered to owner | **A** (recommended): filter at report layer — add `?type=waiting` filter to `/api/reports/*` + hide `type="occupied"` in UI by default + optional toggle. Preserves Flutter parity, hides only the visual mixing. **B**: drop the `type="occupied"` inserts entirely — breaks Flutter parity, loses historical "previous customer dwell time" data forever. **C**: split the report into two side-by-side widgets matching Flutter's original `WaitingTimeReport` + `OccupiedTimeReport` — most faithful, biggest UI change. |
| Re-Reserve safety verified | Yes — `assign()` is the **only** writer of `type="waiting"` (line 165). Every Reserved→Occupied transition terminates in `assign()`, so a `type="waiting"` filter (Option A) cleanly captures every customer-wait, including those that came via Occupied→Re-Reserve→Wait→Assign. Two records per Re-Reserve→Assign flow: one `occupied` at Re-Reserve, one `waiting` at Assign. The waiting row is preserved by the filter. |

### 🟡 OPEN — CR-0022: Report screen shows stale session count until manual refresh

| What | Where |
|---|---|
| Reproduction trace | `/app/memory/CR_LEDGER.md` § CR-0022 ("Owner comments") |
| Root cause (Stage 2) | `frontend/src/hooks/useTableMutations.js` `invalidateAll()` invalidates only `["tables"]`, not `["report", …]`. `frontend/src/hooks/useReport.js` uses `queryKey: ["report", tab, from, to]` with `staleTime: 30_000`. After any session-writing mutation (Assign / Reassign / ReserveFromOccupied), the report query cache is never busted; navigating away then back, or full reload, is the only way to see fresh numbers. |
| Stage 3 gate | **PENDING owner sign-off — single-design fix; ready to apply once approved.** |
| Fix shape | 1-line addition to `invalidateAll()` in `useTableMutations.js`: `queryClient.invalidateQueries({ queryKey: ["report"] })`. Prefix match — invalidates every report query regardless of date range or tab. Zero backend change, zero contract change. UI-only / frontend-only. |

### What the next agent must do

1. **Read CR_LEDGER.md rows CR-0021 + CR-0022 in full** — both have complete Stage 2 discovery summaries.
2. **Call `ask_human`** with the open A/B/C decision for CR-0021 + the simple go/no-go for CR-0022.
3. **Capture verbatim Stage 3 approval** in both CR rows.
4. Proceed to Stage 4 plan → Stage 5 implementation → Stage 6 QA → Stage 7 closure (Δ-20 + Δ-21 in CHANGELOG, CR row updates, AGENT_HANDOFF refresh, this README's "Current migration status" table updated).
5. **Only after both are CLOSED**, propose opening Phase J as the next CR.

### Recent audit trail (most-recent first)

| CR | Status | Δ entry | What it did |
|----|--------|---------|-------------|
| **CR-0022** | 🟡 OPEN @ Stage 3 gate | — | Report cache invalidation |
| **CR-0021** | 🟡 OPEN @ Stage 3 gate | — | Waiting-session report mixing |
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
