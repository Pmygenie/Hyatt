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
| post-I | Waiting-session analytics — report mixing | ✅ COMPLETE (CR-0021, Δ-20, 2026-06-01 — mandatory clauses only) |
| post-I | Waiting-session analytics — report cache invalidation | ✅ COMPLETE (CR-0022, Δ-21, 2026-06-01) |
| post-I | Governance rule Q6 (explicit approval per sub-decision) | ✅ COMPLETE (CR-0023, 2026-06-01) |
| post-I | Rollback of CR-0021 optional toggle | ✅ COMPLETE (CR-0024, Δ-22, 2026-06-01 — Option A) |
| post-I | Lock Occupied-dialog comment + passive card Clear bar | ✅ COMPLETE (CR-0025, Δ-23, 2026-06-01) |
| post-I | Mobile dialog outer-presentation tightening | ✅ COMPLETE (CR-0026, Δ-24, 2026-06-01) |
| post-I | AddDynamicTableDialog mobile parity | ✅ COMPLETE (CR-0027, Δ-25, 2026-06-01) |
| post-I | Hide selected-count + Clear link on mobile (CategoryMultiSelectPanel) | ✅ COMPLETE (CR-0028, Δ-26, 2026-06-01) |
| **J** | **Testing & Validation** | ✅ **COMPLETE (2026-06-02) — 190 tests, all green** |
| K | Deployment Preparation | NOT STARTED |

**Current state** (2026-06-02): Phases A–J are CLOSED. Phase J delivered
190 automated tests (92 backend pytest + 88 frontend Vitest + 10 Playwright
E2E journeys) — all green. **Phase K (Deployment Preparation)** is the
next milestone.

---

## ⚠️ Governance rule Q6 (set 2026-06-01, CR-0023) — READ THIS

**No new functionality, UI control, UX element, toggle, filter,
workflow change, environment switch, or architectural addition may
be implemented unless it has been *explicitly* approved by the
owner.** A verbatim Stage 3 sign-off on a parent option authorises
only the *mandatory* clauses of that option. Any "optional",
"recommended", or "we could also" sub-clause is its own approval
gate. Suggestions stay in the proposal / discovery section of the CR
row until their own approval is captured. Retroactive approval for
an already-shipped unapproved surface is itself a separate CR. Full
text and Stage-4 / Stage-6 / Stage-7 checklists live in
`memory/CR_LEDGER.md` masthead + Authoring rules 7 + 8.

---

## ⚡ Next agent — read this first

**Phase J (Testing & Validation) is COMPLETE** (2026-06-02). 190
automated tests across 3 suites — all green. No CRs are currently OPEN.
**Phase K (Deployment Preparation)** is the next milestone.

### ✅ COMPLETE 2026-06-02 — Phase J: Testing & Validation (190 tests, all green)

| Suite | Tool | Tests | Status |
|-------|------|-------|--------|
| Backend pytest | pytest + pytest-asyncio | 92 | ALL PASS |
| Frontend Vitest | Vitest 4.x | 88 | ALL PASS |
| Playwright E2E | Testing agent (Playwright) | 10 journeys | ALL PASS |

**Backend** (10 test files): state machine transitions (24), reports/exports (13), app state (8), admin CRUD (8), queries+healthz (8), dynamic tables (6), categories (4), architecture C-01 (3), repositories (10), seed (8).

**Frontend** (9 test files): formatRoomId (13), time.js (13), fmtTime (10), categories (9), responsive (12), filtering/sorting (11), useAppStore (10), useSelectionStore (5), sections (4).

**E2E** (10 journeys): startup, pre-breakfast tagging, start breakfast, reserve+assign, close (comment required), clear occupied, dynamic tables, reset, search, reports page.

**Deliverables**: `docs/CI.md` (CI pipeline guide), `docs/PHASE_J_TEST_INVENTORY.md` (complete test inventory & coverage traceability matrix), `frontend/vitest.config.js` (Vitest configuration).

### ✅ CLOSED — CR-0028 (Δ-26): hide selected-count + Clear link on mobile in CategoryMultiSelectPanel

Owner authored the CR Q6-compliant at intake on 2026-06-01 with all 6
clauses explicit and mandatory. Single file, 2 className edits:
`CategoryMultiSelectPanel.jsx:67` row alignment becomes
`justify-center sm:justify-between`; line 68 left cluster gains
`hidden sm:flex`. Below the `sm` (640 px) breakpoint the "X selected"
counter and Clear link are `display: none` and the three category
checkboxes are centred. At `≥ sm` everything reverts to today's
appearance pixel-identical. Owner explicitly forbade any alternative
mobile Clear surface — on mobile, "Clear all selected tables" is
reachable only by re-tapping each selected card individually or by
starting Breakfast. Backend untouched. `CategoryFilterChips.jsx`
explicitly NOT touched (different component).

### ✅ CLOSED — CR-0027 (Δ-25): AddDynamicTableDialog mobile parity

Owner authored the CR directly on 2026-06-01 with every requirement
explicit and mandatory (Q6-compliant at intake). Single file, single
line: `AddDynamicTableDialog.jsx:42` `DialogContent` className now
`w-[calc(100%-2rem)] max-w-[440px] max-h-[calc(100vh-2rem)]
overflow-y-auto rounded-lg p-0 gap-0 [&>button]:hidden`. Width cap
moved 420 → 440 (named by owner) to match the other two dialogs.
Backend untouched. Closes the flagged out-of-scope finding from
CR-0026.

### ✅ CLOSED — CR-0026 (Δ-24): mobile dialog outer-presentation tightening

Owner approved on 2026-06-01: gutter 16 px, `rounded-lg` at all sizes,
max-height + `overflow-y-auto` safety, identical treatment on
`ConfirmResetDialog`. Internal layout / typography / buttons / fields
explicitly out of scope. `TableDialog.jsx:37` and `LifecycleButtons.jsx:75`
gained `w-[calc(100%-2rem)] max-w-[440px] max-h-[calc(100vh-2rem)]
overflow-y-auto rounded-lg`. At viewport `< 472 px` dialog renders with
16 px gutter each side; at `≥ 472 px` desktop / tablet appearance is
pixel-identical to today. Backend untouched.

### ✅ CLOSED — CR-0025 (Δ-23): lock comment field in Occupied dialog + passive card-level Clear bar

Owner approved verbatim on 2026-06-01: *"Approved - go ahead"*. Bundled
two scoped UX changes into a single Q6-compliant CR (zero optional
sub-clauses). Comment field in the Occupied dialog is now `readOnly`
(value still visible and still persisted on Reserve/Reassign — input
cannot be edited). The grey "Clear" bar at the bottom of Occupied
cards stays visible with the same color and label but is no longer
interactive — the dialog's `dlg-btn-clear` is the only actionable
clear path. R-02 (no waiting session on Clear) deliberately preserved
per owner direction.

### ✅ CLOSED — CR-0024 (Δ-22): rollback of CR-0021 optional toggle (Option A)

Owner approved Option A verbatim on 2026-06-01: *"option A approved"*.
The "Include occupied durations" toggle that shipped under CR-0021
without explicit approval has been removed. Specifically: the
`include_occupied` URL param parsing, the iOS-style toggle row, and
all `typeFilter` prop threading from `ReportPage` → `DateRangeCard` →
`DownloadMenu` have been reverted. `useReport` / `fetchCurrentDate` /
`fetchDayWise` / `exportUrl` no longer accept a `type` argument.
Backend filter (default `type="waiting"` on `/api/reports/*`) is
preserved — that was the CR-0021 mandatory clause and the single
source of truth for the report filter going forward.

### ✅ CLOSED — CR-0023 (Q6 governance rule)

Authoring rules 7 + 8 added to `memory/CR_LEDGER.md`. Effective
immediately for all CRs from CR-0024 onward.

### ✅ CLOSED — CR-0022 (Δ-21): Report cache invalidated on session-writing mutations

Owner approved the 1-line fix on 2026-06-01. `invalidateAll()` in
`frontend/src/hooks/useTableMutations.js` now invalidates `["report"]`
in addition to `["tables"]`. Prefix-match flushes every report query
regardless of tab / date range / CR-0021 `type` filter. Zero backend
change.

### ✅ CLOSED — CR-0021 (Δ-20): Report layer now filters by session `type` (Option A — mandatory clauses only)

Owner picked **Option A** on 2026-06-01. Backend: `type:
"waiting" | "occupied" | "all"` query param added to all 4 report
endpoints (JSON + export, both tabs); default `"waiting"`. Legacy
`type`-missing documents are treated as `"waiting"` (defensive `$or`
predicate). The frontend toggle that originally accompanied Δ-20 was
later rolled back under CR-0024 / Δ-22 — see above.

### Recent audit trail (most-recent first)

| CR | Status | Δ entry | What it did |
|----|--------|---------|-------------|
| **CR-0029** | ✅ CLOSED 2026-06-02 | Δ-28 | Strip unused packages from `requirements.txt` (127→35 lines, fixes fresh-pod install failure) |
| **Phase J** | ✅ COMPLETE 2026-06-02 | Δ-27 | Testing & Validation: 190 tests (92 backend + 88 frontend + 10 E2E) — all green |
| **CR-0028** | ✅ CLOSED 2026-06-01 | Δ-26 | Hide selected-count + Clear link on mobile in CategoryMultiSelectPanel |
| CR-0027 | ✅ CLOSED 2026-06-01 | Δ-25 | AddDynamicTableDialog mobile parity with CR-0026 |
| CR-0026 | ✅ CLOSED 2026-06-01 | Δ-24 | Mobile dialog outer-presentation tightening (16 px gutter + rounded-lg + overflow safety) |
| CR-0025 | ✅ CLOSED 2026-06-01 | Δ-23 | Lock Occupied-dialog comment field + passive card-level Clear bar |
| CR-0024 | ✅ CLOSED 2026-06-01 | Δ-22 | Rollback of CR-0021 optional toggle (Option A) |
| CR-0023 | ✅ CLOSED 2026-06-01 | (governance, no Δ) | Q6 governance rule — explicit approval for every sub-decision |
| CR-0022 | ✅ CLOSED 2026-06-01 | Δ-21 | Report cache invalidation on session-writing mutations |
| CR-0021 | ✅ CLOSED 2026-06-01 | Δ-20 | Waiting-session report `type` filter (Option A mandatory clauses; toggle later rolled back via CR-0024) |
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

- ~~**Strip unused LLM deps from `requirements.txt`**~~ → **DONE** (CR-0029, Δ-28, 2026-06-02). 127→35 lines. Fixes fresh-pod `ResolutionImpossible` failure.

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
| Run the test suites | `/app/docs/CI.md` |
| See the full test inventory | `/app/docs/PHASE_J_TEST_INVENTORY.md` |
| Navigate all docs | `/app/docs/README.md` |
