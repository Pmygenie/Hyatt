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
| F | Reservation & Seating Workflow (UI) | COMPLETE (+ CR-0011 + CR-0012 polish) |
| G | Timers & State Sync | COMPLETE (CR-0010 + CR-0013 + CR-0013a, 2026-05-30) |
| H | Search, Filtering, Categories | COMPLETE (CR-0014, 2026-05-30) |
| H+ | Pre-breakfast filter row simplification | COMPLETE (CR-0014c, 2026-05-30) |
| I | Reports & Export | COMPLETE (CR-0015 + CR-0015a, 2026-05-30) |
| post-I | Brand asset (logo + favicon) | COMPLETE (CR-0016 + CR-0016a, 2026-06-01) |
| post-I | Env bootstrap fix | COMPLETE (CR-0017, 2026-06-01) |
| post-I | UI polish (sticky panel + badge + button padding + "+" icon) | COMPLETE (CR-0018, 2026-06-01) |
| post-I | First-second timer stall fix | COMPLETE (CR-0019, 2026-06-01) |
| post-I | Reset confirmation dialog copy trim | COMPLETE (CR-0020, 2026-06-01) |
| post-I | Waiting-session analytics — report mixing | COMPLETE (CR-0021, 2026-06-01) |
| post-I | Report cache invalidation | COMPLETE (CR-0022, 2026-06-01) |
| post-I | Governance rule Q6 | COMPLETE (CR-0023, 2026-06-01) |
| post-I | Rollback of CR-0021 optional toggle | COMPLETE (CR-0024, 2026-06-01) |
| post-I | Lock Occupied-dialog comment + passive card Clear bar | COMPLETE (CR-0025, 2026-06-01) |
| post-I | Mobile dialog outer-presentation tightening | COMPLETE (CR-0026, 2026-06-01) |
| post-I | AddDynamicTableDialog mobile parity | COMPLETE (CR-0027, 2026-06-01) |
| post-I | Hide selected-count + Clear link on mobile | COMPLETE (CR-0028, 2026-06-01) |
| **J** | **Testing & Validation** | **COMPLETE (2026-06-02) — 190 tests, all green** |
| **CR-0030** | **Authentication (Login/Logout via external API proxy)** | **COMPLETE (2026-06-03)** |
| K | Deployment Preparation | **NOT STARTED — NEXT MILESTONE** |

**Current state** (2026-06-03): Phases A-J are CLOSED. CR-0030 delivered
authentication (login screen + logout button + external API proxy + mobile
keyboard-safe dialogs). **Phase K (Deployment Preparation)** is the next milestone.

---

## Q6 Governance rule (set 2026-06-01, CR-0023) — READ THIS

**No new functionality, UI control, UX element, toggle, filter,
workflow change, environment switch, or architectural addition may
be implemented unless it has been *explicitly* approved by the
owner.** Full text and checklists live in `memory/CR_LEDGER.md`.

---

## Next agent — read this first

**CR-0030 (Authentication) is COMPLETE** (2026-06-03). Login screen,
logout button, external API proxy, mobile keyboard-safe dialogs — all
shipped. **Phase K (Deployment Preparation)** is the next milestone.

### COMPLETE 2026-06-03 — CR-0030: Authentication via External API Proxy

| Component | What shipped |
|-----------|-------------|
| Backend `routers/auth.py` | 2 proxy endpoints: `POST /api/auth/login`, `POST /api/auth/logout` |
| Backend `server.py` | Auth router mounted on api_router |
| Backend `.env` | `MYGENIE_AUTH_API_URL=https://preprod.mygenie.online` |
| Frontend `pages/LoginPage.jsx` | Responsive login screen (desktop/tablet/mobile) with SVG logo, brand colors, single eye icon |
| Frontend `store/useAuthStore.js` | Zustand auth store (token + remember me in localStorage/sessionStorage) |
| Frontend `api/auth.js` | Login/logout API calls to backend proxy |
| Frontend `api/client.js` | Bearer token interceptor + 401 auto-redirect to login |
| Frontend `App.js` | `RequireAuth` guard on `/` and `/reports` routes |
| Frontend `components/layout/AppBar.jsx` | Logout button with confirmation dialog |
| Frontend `components/ui/dialog.jsx` | Scroll-based centering + auto-scroll on keyboard open |
| Frontend `components/ui/alert-dialog.jsx` | Same keyboard-safe pattern |

**External APIs proxied (NOT called directly from frontend):**

| Action | External Endpoint |
|--------|-------------------|
| Login | `https://preprod.mygenie.online/api/v1/auth/vendoremployee/login` |
| Logout | `https://preprod.mygenie.online/api/v2/vendoremployee/employee-logout` |

**Test credentials:** `albus@hogwarts.com` / `Qplazm@10` (see `memory/test_credentials.md`)

**Zero DB changes. Zero existing business functionality affected.**

### Dialog keyboard fix (part of CR-0030)

All dialogs (TableDialog, Reset confirm, AddDynamic, Logout confirm) now use a
**scroll-based centering** pattern instead of `fixed top-[50%] translate-y-[-50%]`:

- Overlay: `fixed inset-0 overflow-y-auto` (scrollable)
- Flex wrapper: `min-h-full flex items-center justify-center p-4`
- Content: `relative` (not fixed) — dialog never moves
- Auto-scroll: `focusin` listener calls `scrollIntoView({ behavior: "smooth", block: "center" })` with 300ms delay on any input focus
- Result: zero jitter, keyboard-safe on all devices

### Recent audit trail (most-recent first)

| CR | Status | What it did |
|----|--------|-------------|
| **CR-0030** | CLOSED 2026-06-03 | Authentication: login screen + logout button + external API proxy + keyboard-safe dialogs |
| **CR-0029** | CLOSED 2026-06-02 | Strip unused packages from `requirements.txt` (127->35 lines) |
| **Phase J** | COMPLETE 2026-06-02 | Testing & Validation: 190 tests (92 backend + 88 frontend + 10 E2E) — all green |

For full audit detail see `memory/CR_LEDGER.md`, `docs/CHANGELOG.md`, and `memory/AGENT_HANDOFF.md`.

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
STEP 10 -> /app/docs/CHANGELOG.md                     (every approved delta + IF entry)
STEP 11 -> /app/docs/18_phased_migration_roadmap.md   (phase-by-phase migration plan)
STEP 12 -> Phase-specific docs as needed (see /app/docs/README.md)
```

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
|   |-- test_credentials.md      <- Test account credentials
|-- docs/
|   |-- README.md                <- Documentation index & navigation
|   |-- SOURCE_OF_TRUTH.md       <- Document responsibilities + 7-stage CR flow
|   |-- CHANGELOG.md             <- Approved behavioral changes (delta + IF entries)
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
|   |-- routers/auth.py          <- NEW (CR-0030): Login/logout proxy endpoints
|-- frontend/                    <- React 18 + Zustand + TanStack Query
|   |-- src/pages/LoginPage.jsx  <- NEW (CR-0030): Responsive login screen
|   |-- src/store/useAuthStore.js <- NEW (CR-0030): Auth state management
|   |-- src/api/auth.js          <- NEW (CR-0030): Auth API calls
```

---

## Key technical decisions

| Decision | Choice | Reference |
|----------|--------|-----------|
| Table source mode | Dual-mode: Local (now) + API/POS WebSocket (future) | `docs/21_dual_mode_architecture.md` |
| State machine | 3 states, 7 transitions, optimistic CC | `docs/03_table_state_machine.md` |
| **Auth** | **External API proxy (preprod.mygenie.online) — CR-0030** | `docs/17_authentication_strategy.md` + this README |
| Real-time | Client timers + 10s REST polling (v1) | `docs/16_realtime_timer_strategy.md` |
| Bulk table mgmt | CRUD + CSV/XLSX import, manager-only | `CHANGELOG.md` delta-02 |
| **Dialog positioning** | **Scroll-based centering (keyboard-safe) — CR-0030** | `components/ui/dialog.jsx` |

---

## Quick links

| If you want to... | Read |
|-------------------|------|
| Understand the product | `memory/PRD.md` |
| Know where we stopped | `memory/AGENT_HANDOFF.md` |
| See open questions | `memory/UNKNOWNS.md` |
| See every CR with owner + approval | `memory/CR_LEDGER.md` |
| See runtime invariants | `docs/CONSTRAINTS.md` |
| See all API endpoints | `docs/15_api_blueprint.md` |
| See the DB schema | `docs/14_mongodb_schema.md` |
| See the migration phases | `docs/18_phased_migration_roadmap.md` |
| See all approved changes | `docs/CHANGELOG.md` |
| Understand the CR flow | `docs/SOURCE_OF_TRUTH.md` |
| Run the test suites | `docs/CI.md` |
| See the full test inventory | `docs/PHASE_J_TEST_INVENTORY.md` |
| Navigate all docs | `docs/README.md` |
| **See test credentials** | **`memory/test_credentials.md`** |
