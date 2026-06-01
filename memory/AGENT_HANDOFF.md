# Agent Handoff — Operational Continuity

> Last updated: 2026-06-01 (CR-0016, CR-0016a, CR-0017, CR-0018, CR-0019, CR-0020 all CLOSED. **CR-0021 + CR-0022 OPEN at Stage 3 gate** — awaiting owner approval, no implementation started.)

---

## ⚡ Next Agent — Read This First

**TWO CRs are OPEN at the Stage 3 governance gate.** They block any new
phase work (including Phase J). Do not skip these. Owner has reviewed
the Stage 2 root-cause analysis for both but has NOT yet given the
verbatim Stage 3 sign-off.

### 🟡 CR-0021 — Reports mix `type="occupied"` rows with `type="waiting"` rows

**Owner report (2026-06-01)**: After Reassign on R#006 (Occupied → Reassign → Occupied), a "waiting session" appears in the report. Also: 2 sessions instead of 3 after Re-Reserve→Assign. (Counter-check: 2 records ARE correct per Flutter — one `occupied` at Re-Reserve + one `waiting` at Assign. The visible miscount = "occupied" rows leaking into the displayed "waiting" count.)

**Root cause** (Stage 2 confirmed):
- `backend/services/tables_service.py` writes `type="occupied"` rows in BOTH `reassign()` (lines 266-277) and `reserve_from_occupied()` (lines 322-333). The `assign()` method (lines 161-172) is the **only** writer of `type="waiting"`.
- `backend/services/reports_service.py:31-57` pulls every session in the date range with NO `type` filter; the per-room aggregate (`n`, `_sum`, `max_seconds`, `min_seconds`) folds both types together.
- Frontend `components/report/SessionRow.jsx` / `RoomCard.jsx` / `CurrentDateView.jsx` never reference `type`.
- **Per Flutter parity** (`docs/03_table_state_machine.md` row 73 + `docs/14_mongodb_schema.md` lines 113, 227-228, 239-241), the data writes are CORRECT — Flutter maintained two SP keys (`waiting_time_<code>` + `waitingtime_<code>`) that the migration unified under the `type` discriminator. The drift is in the **report UI**, which lost Flutter's two-widget visual separation (`WaitingTimeReport` + `OccupiedTimeReport`).

**Re-Reserve safety verified**: A `type="waiting"` UI filter is safe. `assign()` is the sole writer of `type="waiting"`, and every Reserved→Occupied transition (whether via Available→Reserve or Occupied→Re-Reserve) terminates in that one call. No customer-wait data can be hidden under Option A.

**Three options awaiting owner pick** (Stage 3):
- **A** (agent recommendation): filter at the report layer — `?type=waiting` query param on `/api/reports/*` + UI hides `type="occupied"` by default + optional toggle. Preserves Flutter parity, keeps both data streams in DB, low effort.
- **B**: drop the `type="occupied"` insert blocks entirely. Breaks Flutter parity, loses historical occupied-duration data permanently.
- **C**: split the report into two side-by-side widgets matching Flutter's `WaitingTimeReport` + `OccupiedTimeReport`. Highest parity, biggest UI change.

**Action for next agent**: call `ask_human` to capture owner's verbatim A/B/C decision, then advance the CR row through Stages 4 → 7.

### 🟡 CR-0022 — Report screen shows stale session count after Reserve→Assign

**Owner report (2026-06-01)**: After a fresh Reserve→Assign on R#006 (already had 3 sessions), the report still shows 3 until you navigate away + back or refresh the page.

**Root cause** (Stage 2 confirmed):
- `frontend/src/hooks/useTableMutations.js:52-54` `invalidateAll()` only invalidates `["tables"]`, not `["report", …]`.
- `frontend/src/hooks/useReport.js:9` uses `queryKey: ["report", tab, from, to]` with `staleTime: 30_000`.
- Reports cache is never busted by session-writing mutations.

**Fix shape** (single design — agreed pre-implementation): add `queryClient.invalidateQueries({ queryKey: ["report"] })` to `invalidateAll()`. Prefix match — invalidates every report query regardless of range. 1-line frontend change. Zero backend / contract impact.

**Action for next agent**: call `ask_human` for go/no-go (bundle with CR-0021 ask), then advance through Stages 4 → 7.

### After both CRs close

Phase J (Testing & Validation) remains the next roadmap milestone. Open as a new CR (candidate CR-0023). Walk all 7 stages per the same governance pattern used for CR-0015 (Phase I).

### Deferred follow-up (not blocking)

- **Strip unused LLM deps from `requirements.txt`** (raised by CR-0017). `emergentintegrations==0.1.2` + bundled `litellm 1.80.0` wheel break `pip install -r requirements.txt` on this pod's arch; neither package is used by MyGenie runtime. Promote to its own CR when scoped.
- **Server clock-skew compensation** (`useServerClockSkew` hook) — pre-existing CR-0013a deferral.

---

## CR-0022 — OPEN at DISCOVERY (report cache invalidation, 2026-06-01)

Stage 2 root-cause and fix design captured in CR_LEDGER.md row CR-0022 and in the "Next Agent — Read This First" block above. Single-design fix; ready to apply once Stage 3 owner sign-off is captured.

---

## CR-0021 — OPEN at DISCOVERY (waiting-session report mixing, 2026-06-01)

Stage 2 root-cause + Flutter-parity audit captured in CR_LEDGER.md row CR-0021 and in the "Next Agent — Read This First" block above. Three options (A/B/C) on the table; owner has NOT yet picked.

---

## CR-0020 — Closed (Reset dialog copy trim, 2026-06-01)

### Locked decision (Δ-19)

Reset confirmation dialog description trimmed from two sentences to one. The trailing reassurance sentence — *"**Reports remain intact** — waiting sessions are preserved for analytics."* — was removed at owner request (Option A out of A/B/C presented at Stage 3). Final copy: *"All reservations and seated tables will be cleared. Dynamic tables will be removed."*

### Files delivered

| Path | Change |
|---|---|
| `frontend/src/components/controls/LifecycleButtons.jsx` | MOD — 3-line trim inside `<AlertDialogDescription>` of `<ResetButton>`. All `data-testid` selectors preserved. |

### Trade-off acknowledged

Removed sentence was load-bearing UX reassurance for hostesses worried about wiping historical analytics. Owner accepted the trade-off in writing. Server reset behaviour and C-06 (append-only `waiting_sessions` across reset) are unchanged — only the UI copy was simplified.

### QA outcome

| Bar | Result |
|---|---|
| Lint (ESLint × 1 file) | ✅ Clean |
| Backend pytest | n/a — copy-only |
| Visual smoke | ✅ Playwright text scrape confirms neither "Reports remain intact" nor "preserved for analytics" remains in the DOM |

---

## CR-0019 — Closed (first-second timer stall fix, 2026-06-01)

### Root cause (Stage 2)

Three pieces interacted to produce a 1.0–2.0 s "0s" stall on the first second after Reserve:
1. **Single global `setInterval(1000)`** in `useTimerTick.js`, anchored at `<HomePage>` mount time `T0`. Beats land at `T0, T0+1000, …` independent of any reserve click.
2. **`Math.floor((Date.now() − waiting_start_time) / 1000)`** in `utils/time.js:40` — reads `0` while elapsed < 1000 ms.
3. **`ReservedCard` only re-renders on `tick`** (`useMemo([waiting_start_time, tick])`).

Worst case: click 1 ms after a tick → next beat at +999 ms (still floors to 0) → next beat at +1999 ms (finally 1) → user sees "0s" for almost 2 s, then "1s".

### Fix (Stage 5, Δ-18)

1. `useTimerTick.js` — hoisted `intervalId` to module scope; exported `resyncTick()` that immediately calls `bumpTick()` AND, if the interval is running, clears + restarts it so the next beat lands at `Date.now() + 1000`. Single-fanout architecture (C-17) preserved.
2. `useTableMutations.js` — call `resyncTick()` in `onSuccess` of `useReserveTable`, `useReassignTable`, `useReserveFromOccupied` (the three mutations that start/restart a waiting timer).

### Locked decisions (Δ-18)

| # | Decision |
|---|---|
| 1 | Module-level `_intervalId` in `useTimerTick.js` — preserves C-17 single-fanout (one interval, not per-card). |
| 2 | `resyncTick()` exported; behaviour = `bumpTick()` + (if visible) `clearInterval`+`setInterval` realigning to `Date.now()`. |
| 3 | Scope = Reserve + Reassign + ReserveFromOccupied (owner-approved 1a). Assign explicitly NOT in scope — occupied-minute aliasing is invisible at minute granularity. |
| 4 | `Math.floor` formula in `utils/time.js` **unchanged**. Pure refresh-cadence fix. |
| 5 | C-15 / C-16 / C-17 / C-18 all preserved. |

### Files delivered

| Path | Change |
|---|---|
| `frontend/src/hooks/useTimerTick.js` | MOD — module-level interval handle + exported `resyncTick()`. |
| `frontend/src/hooks/useTableMutations.js` | MOD — import `resyncTick` + call it in 3 mutation `onSuccess` callbacks. |

### QA outcome (Stage 6)

| Bar | Result |
|---|---|
| Lint (ESLint × 2 files) | ✅ Clean |
| Backend pytest | n/a — zero backend changes |
| Frontend unit | ⚠️ Specs not authored — folded into Phase J |
| Playwright timing measurement | ✅ First "1s" landed at +1179 ms (vs ~1000–2000 ms pre-fix). ~179 ms overage = request round-trip latency. |
| Manual smoke | ✅ Reserve R#003 → "0s" → "1s" within ~1.2 s. |

---

## CR-0018 — Closed (UI polish: sticky panel + Emergent badge + button padding + "+" icon)

### Locked decisions (Δ-17)

| # | Decision |
|---|---|
| 1 | `<CategoryMultiSelectPanel />` lifted from `HomePage.jsx` into `<AppBar>` as a 4th row gated on `!breakfastStarted` (Option A). Inherits header `sticky top-0 z-50` — panel y stays at 62 px after `scrollTo(0, 4000)`. |
| 2 | `<script src="https://assets.emergent.sh/scripts/emergent-main.js">` removed from `public/index.html`. Inline `<a id="emergent-badge">…</a>` block removed; hidden empty stub anchor retained as defensive no-op. Owner accepted platform-rebuild re-injection caveat. |
| 3 | `AddExtraTableButton.jsx` padding `py-3` → `py-4` (~56 px tall). |
| 4 | `AvailableCard.jsx` plus-icon container 44×44 → 40×40 (glyph size unchanged). |

### Files delivered

| Path | Change |
|---|---|
| `frontend/src/components/layout/AppBar.jsx` | MOD — import + render `<CategoryMultiSelectPanel />` as gated 4th row |
| `frontend/src/pages/HomePage.jsx` | MOD — drop panel mount; trim unused `useAppStore`/`breakfastStarted` |
| `frontend/public/index.html` | MOD — remove `emergent-main.js` script + inline badge anchor |
| `frontend/src/components/controls/AddExtraTableButton.jsx` | MOD — `py-3` → `py-4` |
| `frontend/src/components/card/AvailableCard.jsx` | MOD — plus-icon container 44 → 40 |

### QA outcome (Stage 6)

| Bar | Result |
|---|---|
| Visual smoke desktop 1920×800 | ✅ Panel sticky at y=62 after scroll-to-4000; emergent badge `display: none`; "Made with Emergent" text node absent from DOM; plus-icon bounding box = 40×40. |
| Backend pytest | n/a — frontend-only. |
| Frontend unit + Playwright | ⚠️ Not authored this session — folded into Phase J. |

---

## CR-0017 — Closed (env bootstrap: install missing deps + seed)

### Root cause (Stage 2)

After pulling branch `Emergent_01_06_26_09_38`, `pip install -r backend/requirements.txt` aborted with `ResolutionImpossible` on the `emergentintegrations==0.1.2 ↔ litellm 1.80.0` pin (litellm wheel has no distribution for this pod's arch). Pip's resolver aborts the entire batch on first conflict, so all *other* deps including `openpyxl` and `reportlab` were left uninstalled. Backend supervisor crashed at import time. Additionally, the fresh pod's Mongo had no `tables` collection.

### Fix (Stage 5)

1. `pip install openpyxl` (3.1.5 + et-xmlfile 2.0.0).
2. `pip install reportlab` (4.5.1).
3. `sudo supervisorctl restart backend` — clean startup, MongoDB ping OK.
4. `cd /app/backend && python -m scripts.seed_v1` — 177 tables + 1 `app_state` doc.

### Verification

| Bar | Result |
|---|---|
| Backend supervisor status | ✅ RUNNING |
| `GET /api/tables` | ✅ 200, count = 177 |
| Frontend renders all sections | ✅ Verified screenshot |
| Reports endpoints | ✅ Live (Phase I delivery from CR-0015) |

### Deferred follow-up (NEW backlog item — not blocking)

- **Strip unused LLM deps from `requirements.txt`** to make a single `pip install -r requirements.txt` succeed on this arch. `grep -r emergentintegrations /app/backend/` returns zero hits — these packages are not actually used by MyGenie runtime. Safe removals: `emergentintegrations==0.1.2`, and the `litellm` entry sourced from `customer-assets.emergentagent.com/internal-asset/library/litellm-1.80.0-py3-none-any.whl`. Not done in this CR to honour the environment-protection rule about not rewriting deps files without explicit owner sign-off. Promote to its own CR (CR-0020 candidate) when scoped.

---

## CR-0016a — Closed (favicon-only swap to dedicated favicon asset)

| # | Decision (Δ-15a) |
|---|---|
| 1 | New `frontend/public/favicon.png` committed (28.4 KB). |
| 2 | `public/index.html` two `<link>` tags (`rel=icon` + `apple-touch-icon`) repointed `mygenie-logo.png` → `favicon.png`. |
| 3 | Header `<img data-testid="app-logo">` still points at `/mygenie-logo.png` — explicit owner directive "remember only for favicon". |
| 4 | Frontend restarted (CRA expands `%PUBLIC_URL%` at server boot, not on hot reload). |

Verified: favicon `link[rel=icon].href === '/favicon.png'`, HTTP 200; header logo `naturalWidth === 47`; title = "MyGenie Hostess".

---

## CR-0016 — Closed (MyGenie logo in header + initial favicon)

| # | Decision (Δ-15) |
|---|---|
| 1 | Customer-supplied asset committed at `frontend/public/mygenie-logo.png` (1.9 KB green-hat / orange "ug" face PNG). |
| 2 | `AppBar.jsx` brand cell: grey `<div>MG</div>` placeholder replaced with `<img src="/mygenie-logo.png" alt="MyGenie Hostess logo" class="rounded-lg shrink-0 object-contain" style={{width:36, height:36}}>`. `data-testid="app-logo"` preserved. |
| 3 | `public/index.html`: `<link rel=icon>` + `apple-touch-icon` added; `<title>` → "MyGenie Hostess"; meta description updated. |

---

## CR-0015a — Closed (Phase I UI polish pass 1, 2026-05-30)

Five UI corrections after CR-0015 closure:
1. Header: dropped "Back" text and pluralised "Reports" — now `← Report`.
2. Tabs: replaced green-bar+white-pill design with **underline tabs** (white bg, orange underline + bold orange text on active, gray on inactive). Modern, accessible, contrast-safe.
3. Date + Quick-filter merged into single card: desktop/tablet = one inline row; mobile = two rows (From+To same row, chips on next).
4. Room cards now default to **all collapsed**; tap header to expand one.
5. Day Wise table: cells `text-center` + vertical column dividers + row hover state.

Files: `ReportPage.jsx`, `ReportTabs.jsx`, `DateRangeCard.jsx` (rewritten), `DayWiseTable.jsx` (rewritten). Lint clean (4/4). Visual smoke at 1920px both tabs ✅.

---

## CR-0015 — Closed (Phase I — Reports & Export)

### Locked decisions (Δ-14)

| # | Decision |
|---|---|
| 1 | Two tabs: `Current Date Report` (cards) + `Day Wise Report` (flat table) |
| 2 | 5-card Summary on Current Date tab — Rooms / Sessions / Avg / Max / Min, locked palette per C-27 |
| 3 | Day Wise = flat 6-column table; **Date column leftmost, sticky** on mobile horizontal scroll (U-I-06, "a.2.yes") |
| 4 | Week chip = last 7 days inclusive of today |
| 5 | Timezone = Asia/Kolkata midnight boundaries (C-26) |
| 6 | PDF library = `reportlab` (default applied — Q3 skipped by customer) |
| 7 | Active tab pill = white bg + orange `#F97316` text on green `#22C55E` bar (passes WCAG AA at small sizes) |
| 8 | First room expanded; rest collapsed |
| 9 | URL state: `tab`, `from`, `to` encoded for shareability |
| 10 | Both `waiting` and `occupied` session types merged in room totals (fixes Flutter bug R-01) |

### Files delivered

**Backend** (9 new + 1 modified):
- `backend/core/tz.py` (NEW) — `ist_day_bounds(d)`, IST helpers per C-26
- `backend/utils/__init__.py` (NEW)
- `backend/utils/fmt_time.py` (NEW) — `fmt_time(s)`, `fmt_clock(dt)`
- `backend/services/reports_service.py` (NEW) — aggregation pipelines
- `backend/services/report_exporters/__init__.py` (NEW)
- `backend/services/report_exporters/xlsx.py` (NEW) — Flutter parity orange Room cells
- `backend/services/report_exporters/csv_.py` (NEW)
- `backend/services/report_exporters/pdf.py` (NEW) — reportlab A4 portrait
- `backend/routers/reports.py` (NEW) — 4 endpoints (2 JSON + 2 streamed file)
- `backend/server.py` (MOD) — mount reports router
- `requirements.txt` — add `reportlab`

**Frontend** (15 new + 2 modified):
- `frontend/src/utils/fmtTime.js` (NEW)
- `frontend/src/api/reports.js` (NEW)
- `frontend/src/hooks/useReport.js` (NEW)
- `frontend/src/pages/ReportPage.jsx` (NEW) — `/reports` route with URL state
- `frontend/src/components/report/ReportTabs.jsx` (NEW)
- `frontend/src/components/report/DateRangeCard.jsx` (NEW)
- `frontend/src/components/report/QuickFilterRow.jsx` (NEW)
- `frontend/src/components/report/DownloadMenu.jsx` (NEW)
- `frontend/src/components/report/SummaryGrid.jsx` (NEW)
- `frontend/src/components/report/StatCard.jsx` (NEW)
- `frontend/src/components/report/RoomCard.jsx` (NEW)
- `frontend/src/components/report/SessionRow.jsx` (NEW)
- `frontend/src/components/report/DayWiseTable.jsx` (NEW)
- `frontend/src/components/report/EmptyState.jsx` (NEW)
- `frontend/src/components/report/LoadingSkeleton.jsx` (NEW)
- `frontend/src/App.js` (MOD) — `/reports` route
- `frontend/src/components/layout/AppBar.jsx` (MOD) — `📊` icon navigates to `/reports`

**Docs**: `CR_LEDGER.md` (CR-0015 CLOSED), `UNKNOWNS.md` (U-I-01..06 RESOLVED), `CHANGELOG.md` (Δ-14), `CONSTRAINTS.md` (C-26 + C-27), `discovery/phase_i_discovery.md` (NEW LOCKED), `plans/phase_i_plan.md` (NEW LOCKED).

### Endpoints exposed

```
GET /api/reports/current-date?from=YYYY-MM-DD&to=YYYY-MM-DD
GET /api/reports/day-wise?from=YYYY-MM-DD&to=YYYY-MM-DD
GET /api/reports/current-date/export?from=...&to=...&format=xlsx|csv|pdf
GET /api/reports/day-wise/export?from=...&to=...&format=xlsx|csv|pdf
```

### QA outcome (Stage 6)

| Bar | Result |
|---|---|
| Lint (ESLint × 7 files) | ✅ Clean |
| Lint (ruff × 5 files) | ✅ Clean |
| Backend smoke (curl × 5 endpoints) | ✅ JSON shapes correct; XLSX `PK\x03\x04` magic; PDF `%PDF-` magic; CSV Flutter-parity layout |
| Visual smoke desktop 1920px Current Date tab | ✅ 5 cards rendered with locked palette; R#436 card expanded by default; orange badge visible; active tab pill orange text on white |
| Visual smoke desktop 1920px Day Wise tab | ✅ 6 columns; Date leftmost; Avg green / Max red / Min purple cells; orange pill on RIGHT |
| Backend pytest | n/a (deferred to Phase J) |
| Frontend unit + Playwright | n/a (deferred to Phase J) |

---

## CR-0014c — Closed (Phase H pre-breakfast filter row simplification)

### Locked decisions (Δ-13c)

| # | Decision |
|---|---|
| 1 | `<ModeTabs />` hidden pre-breakfast via component-level self-gate (C-25) |
| 2 | `<CategoryFilterChips />` unchanged (already self-gates) |
| 3 | `<SearchField />` stays mounted pre-breakfast; width grows to fill row |
| 4 | Desktop pre-bk search: `w-full max-w-md` (~448px) centred |
| 5 | Tablet pre-bk search: `flex-1` (fills row 2) |
| 6 | Mobile pre-bk search: always-expanded input (no icon-collapse) |
| 7 | `selectedMode` cleared in `useResetApp.onSuccess` AND `useStartBreakfast.onSuccess` (C-25 amends C-22) |

### Files delivered

| Path | Change |
|---|---|
| `frontend/src/components/appbar/ModeTabs.jsx` | MOD — `breakfastStarted` selector + early-return self-gate |
| `frontend/src/components/appbar/SearchField.jsx` | MOD — width variants per breakfast state + new mobile pre-bk branch |
| `frontend/src/components/layout/AppBar.jsx` | MOD — mobile row 2 branches on `breakfastStarted` before icon-collapse state machine |
| `frontend/src/hooks/useTableMutations.js` | MOD — `useResetApp` + `useStartBreakfast` `onSuccess` clear `selectedMode` |
| `docs/discovery/cr_0014c_discovery.md` | NEW — Stage 2 D&A artefact |
| `docs/plans/cr_0014c_plan.md` | NEW — Stage 4 plan artefact |
| `docs/CHANGELOG.md` | MOD — Δ-13c entry |
| `docs/CONSTRAINTS.md` | MOD — C-25 entry |
| `memory/CR_LEDGER.md` | MOD — CR-0014c row CLOSED |
| `memory/UNKNOWNS.md` | MOD — U-H-05/06/07/08 RESOLVED |

### QA outcome (Stage 6)

| Bar | Result |
|---|---|
| Lint (ESLint) | ✅ Clean on all 4 changed files |
| Backend pytest | n/a — frontend-only change (no API, no model touched) |
| Frontend unit | ⚠️ Specs not authored this session — folded into Phase J backlog |
| Playwright E2E | ⚠️ Not run this session per standing owner directive. Manual visual smoke at desktop 1920px replaced the bar: pre-bk `mode-tabs=0`, post-bk `mode-tabs=3` (one per breakpoint), Reset re-clears mode + re-widens search to 402px. |

The Playwright bar is satisfied at the **manual smoke** level for this CR. A
follow-up "author cr-0014c-specific e2e scenarios" task should land in Phase J
(Testing & Validation) alongside the existing `phase_h_filtering.spec.ts`.

---

## Phase G — Closed (CR-0010)

### Locked decisions (Δ-11)

| # | Decision |
|---|---|
| 1 | Polling interval = `10000ms`, configurable via `REACT_APP_POLL_INTERVAL_MS` |
| 2 | Pause polling when `document.visibilityState === 'hidden'` |
| 3 | Tick lives in Zustand store (`useAppStore.tick` + `bumpTick`) |
| 4 | No "last refreshed" badge (silent refresh) |
| 5 | `staleTime: 0` on `useTables` (reconcile-on-mount) |
| 6 | Pause polling while any mutation is in flight (`useIsMutating()`) |

### Files delivered

| Path | Change |
|---|---|
| `frontend/src/hooks/useTimerTick.js` | **NEW** — global 1s tick + visibilitychange handler |
| `tests/e2e/phase_g_clock.spec.ts` | **NEW** — clock advance scenario |
| `tests/e2e/phase_g_reload.spec.ts` | **NEW** — reload persistence scenario |
| `tests/e2e/phase_g_two_tab.spec.ts` | **NEW** — two-tab sync scenario |
| `frontend/src/store/useAppStore.js` | + `tick: 0`, `bumpTick()` |
| `frontend/src/hooks/useTables.js` | + `refetchInterval` (env-configurable), `refetchOnWindowFocus`, mutation-pause, `staleTime: 0` |
| `frontend/src/hooks/useTableMutations.js` | + exported `useIsAnyMutationPending` helper |
| `frontend/src/components/card/ReservedCard.jsx` | + `tick` selector + `useMemo` over `waitingDisplay` |
| `frontend/src/components/card/OccupiedCard.jsx` | + `tick` selector + `useMemo` over `elapsedDisplay` |
| `frontend/src/pages/HomePage.jsx` | + `useTimerTick()` mount at top |

### QA outcome (Stage 6)

| Bar | Result |
|---|---|
| Lint (ESLint) | ✅ Clean on all 7 changed files |
| Backend pytest | n/a — waived (zero backend changes, per `/app/docs/plans/phase_g_plan.md` §7.2) |
| Frontend unit | ⚠️ Specs not authored this session — added to Phase J backlog |
| Playwright E2E | ⚠️ 3 spec files authored at `tests/e2e/phase_g_*.spec.ts`; not executed this session per owner directive ("Don't run any test agent"). Ready for next CI cycle. |

The Playwright bar is satisfied at the **spec authoring** level. A
follow-up "execute the suite" task should land in Phase J (Testing &
Validation) per the roadmap.

---

## Implementation Log

| Date | Phase | Delivered |
|------|-------|-----------|
| 2026-01 | A | 22 architecture & migration planning documents |
| 2026-01 | B | Backend + frontend skeletons, deps, Tailwind config, health endpoints |
| 2026-01 | C | Pydantic models, repositories, idempotent seed (177 tables), 18 passing tests |
| 2026-02 | Docs | Dual-mode architecture (doc 21), CHANGELOG deltas, roadmap update |
| 2026-05-29 | D | Provider layer, service layer, router layer (14 endpoints) |
| 2026-05-29 | D' | Admin CRUD (create/update/delete) + CSV/XLSX bulk import (4 new endpoints) |
| 2026-05-29 | E | Frontend foundation: read-only grid, 3 card types, category colors, responsive |
| 2026-05-29 | F | Reservation & seating UI: 3 dialog variants + dynamic table dialog + category multi-select + lifecycle controls + optimistic mutations |
| 2026-05-29 | Gov | CR-0008 (introduce Stage 2 D&A) + CR-0009 (harden 7 stages, mandatory owner approval gate, 4-bar QA rule, retrofit discovery docs A–F) |
| 2026-05-29 | F+ | CR-0011 UI/UX polish: 8 issues fixed (panel position, optimistic categories, dialog header, location row, card uniform layout, NR label, dividers, comment icon) + pre-existing Reserve/Reassign comment bug |
| 2026-05-29 | F+ | CR-0012 card-layout & typography polish: replaced aspect-ratio sizing with `grid-auto-rows minmax(135px, auto)`; unified 11px text scale across all card elements; tightened NR label + divider margins; action bar height-locked; verified at 768/1280/1920 viewports |
| 2026-05-30 | G | CR-0010 closed: global 1s tick + 10s mutation-aware polling + pause-on-hidden tab + cards re-render via tick selector. 7-stage governance flow completed end-to-end. |
| 2026-05-30 | G+ | CR-0013 hotfix closed: surfaced via customer IST screenshot ("330 Min 17s" on a just-reserved card). Two stacked bugs identified — pre-formatted `reservation_time` and naïve datetime serialisation. Pydantic field_validator coerces Mongo's naïve datetimes to UTC; `_format_clock_time` removed; client `time.js` adds defensive `Z`-append guard and new `formatReservationTime` helper. Verified via live API + UI screenshot (R#001 shows `13s` not `330 Min`). |
| 2026-05-30 | G+ | CR-0013a cosmetic patch closed: post-CR-0013, server↔client clock skew became visible as `-2s` / `-1 Min` on fresh cards. Floor-at-zero applied to `formatElapsedMin` and `formatWaiting` in `time.js`. Reports unaffected — `waiting_sessions.seconds` is server-computed from same-machine timestamps. Proper fix (`useServerClockSkew`) deferred. |
| 2026-05-30 | H | CR-0014 closed: Phase H — search/filtering/categories. New `useFilteredTables` selector + 3 AppBar controls (ModeTabs / SearchField / CategoryFilterChips). Responsive 1/2/3-row AppBar layout. `Waiting` mode horizontal-scroll layout. Within-section sort by `(statusPriority, extractNumber)` per Option A approval (C-24). Backend untouched. Playwright suite authored (`phase_h_filtering.spec.ts`, 9 scenarios) — execution deferred to Phase J. |
| 2026-05-30 | H | CR-0014a closed: 6-issue Phase H polish. (1) Unified pill geometry across tabs/search/chips. (2) Dropped "All" pill — active-tab-reclick toggles to null. (3) Optimistic chip toggle via mutation `onMutate`+`onError` rollback. (4) Search bar 240px→144px. (5) Mobile rebuilt: tabs ALWAYS visible Row 2; chips+circular🔍 share Row 3; expand swaps chips for full-row search input. Desktop search centred. (6) Waiting view becomes flat responsive grid (no sections/dividers/NR/AddExtra), sorted by `waiting_start_time` ASC, regular+dynamic intermixed. |
| 2026-05-30 | H | CR-0014b closed: 5 polish corrections after iPhone+iPad review. (1) `rounded-full`→`rounded-md` on tabs/chips/search to match Reset (mobile collapsed icon stays a circle). (2) Mobile search 🔍 moved to TABS row; on expand tabs hide (chips stay). (3) Mobile chips centred. (4) Tablet row = 3-section flex (tabs LEFT · search CENTRE · chips RIGHT). (5) Tablet row `pt-3` breathing room. |
| 2026-05-30 | H+ | CR-0014c closed: pre-breakfast filter row simplification. `<ModeTabs />` self-gates on `breakfast_started` (returns null pre-breakfast) — matches existing `CategoryFilterChips.jsx` precedent (C-25). `<SearchField />` stays mounted pre-breakfast and grows to `w-full max-w-md` (~448px capped) on desktop / `flex-1` on tablet+mobile, so the row never has a lonely 144px input floating in empty space. Mobile row 2 skips the icon-collapse state machine pre-breakfast — search input renders always-expanded. `selectedMode` is cleared to `null` in both `useResetApp.onSuccess` and `useStartBreakfast.onSuccess` so a previously-active tab never silently survives a lifecycle transition (C-25 amends C-22). 4 files touched (ModeTabs, SearchField, AppBar, useTableMutations). Visual smoke at desktop 1920px confirmed: tabs hidden pre-breakfast, tabs visible post-breakfast, Reset clears mode + re-widens search. |
| 2026-06-01 | brand | CR-0016 closed: owner-supplied MyGenie logo (1.9 KB green-hat/orange-face PNG) committed at `frontend/public/mygenie-logo.png`. `AppBar.jsx` `MG` placeholder replaced with `<img>` at 36×36; `index.html` favicon + apple-touch-icon links + `<title>` updated to "MyGenie Hostess". |
| 2026-06-01 | brand | CR-0016a closed: dedicated higher-resolution `favicon.png` (28.4 KB) added; the two `<link>` tags in `index.html` repointed `mygenie-logo.png` → `favicon.png`. Header `<img>` kept on `mygenie-logo.png` per explicit owner directive ("remember only for favicon"). Frontend restarted to flush CRA's `%PUBLIC_URL%` resolution. |
| 2026-06-01 | env / IF-03 | CR-0017 closed: backend was 502'ing after fresh-pod branch checkout because `pip install -r requirements.txt` aborted on the `emergentintegrations`↔`litellm` arch-incompatible wheel — `openpyxl` and `reportlab` left uninstalled, supervisor crashed on import. Installed both packages individually + ran `python -m scripts.seed_v1` (177 tables + app_state). `GET /api/tables` → 200 count=177; UI renders all sections. Follow-up to strip unused LLM deps from `requirements.txt` promoted to deferred backlog. |
| 2026-06-01 | UI | CR-0018 closed: 4 polish issues in one pass. (1) `<CategoryMultiSelectPanel />` lifted from `HomePage.jsx` into `<AppBar>` as a 4th sticky row gated on `!breakfastStarted` (Option A) — panel y=62 after `scrollTo(0, 4000)`. (2) `assets.emergent.sh/scripts/emergent-main.js` script + `<a id="emergent-badge">` block removed from `public/index.html`; hidden empty stub anchor retained. (3) `AddExtraTableButton.jsx` `py-3` → `py-4`. (4) `AvailableCard.jsx` plus-icon container 44×44 → 40×40. |
| 2026-06-01 | UX | CR-0019 closed: first-second timer stall (interval-phase aliasing) fixed. `useTimerTick.js` refactored — interval handle hoisted to module scope, new exported `resyncTick()` does one immediate `bumpTick()` + (if visible) `clearInterval`+`setInterval` to phase-realign next beat to `Date.now()+1000`. `useTableMutations.js` calls `resyncTick()` in `onSuccess` of Reserve / Reassign / ReserveFromOccupied. Verified via Playwright timing: first "1s" lands at +1179 ms after click (pre-fix worst case ~2000 ms; ~179 ms overage = request RTT). `Math.floor` formula unchanged; C-15 / C-16 / C-17 / C-18 all preserved; zero backend / reporting / state-machine / persisted-data impact. |
| 2026-06-01 | copy | CR-0020 closed: Reset confirmation dialog trimmed to single-sentence description ("All reservations and seated tables will be cleared. Dynamic tables will be removed."). The "**Reports remain intact** — waiting sessions are preserved for analytics." sentence was removed at owner request (Option A). Server reset behaviour and C-06 append-only invariant unchanged. 1-file change to `LifecycleButtons.jsx`. |

---

## Active Task

**None.** CR-0019 (timer stall) closed. All today's CRs (CR-0016, CR-0016a, CR-0017, CR-0018, CR-0019) are CLOSED. Awaiting next user instruction. Phase J (Testing & Validation) remains the next roadmap-level milestone.

---

## Completed: Phase F Details

### Locked Design Decisions (this session)

| # | Decision |
|---|---|
| 1 | Close form comment → **single-line input** (`<Input>`) |
| 2 | Reserved/Occupied dialogs → **pre-fill with current reservation data** |
| 3 | Reserve-from-Occupied → **same-party edit** (pre-filled) |
| 4 | `location_type` → already in payload (Indoor/Outdoor enum) — no backend work |
| 5 | "Room Number" in dialog header → **table `code`** (e.g. `R#012`) — pure relabel |

### Mutation infrastructure
- `api/mutations.js` — Axios POST helpers for all 10 mutating endpoints (state machine + dynamic + category bulk + lifecycle). Sends `If-Match: <version>` header.
- `hooks/useTableMutations.js` — TanStack `useMutation` wrappers for each:
  - `useReserveTable` / `useAssignTable` / `useCloseTable` / `useClearTable`
  - `useReassignTable` / `useReserveFromOccupied`
  - `useCreateDynamicTable` / `useBulkUpdateCategories`
  - `useStartBreakfast` / `useResetApp`
  - **409 Conflict** → `toast.error("Table state changed — refreshing")` + invalidate `['tables']`
  - Other errors → `toast.error(error.detail || ...)`

### Dialog system (`components/dialog/`)
- `TableDialog.jsx` — shell + status router (Available/Reserved/Occupied)
  - Header: "ROOM NUMBER" label + `table.code`, close icon (×)
  - Backdrop / ESC / × all close; focus trap via Radix `Dialog`
- `DialogFieldGroup.jsx` — shared body (Table Number / Adult / Children / Comment / Location radio)
  - Helpers: `buildInitialValues(table)`, `buildPayload(values, opts)`
- `AvailableForm.jsx` — buttons: `Reserve` (yellow `#F5C518`) · `Assign` (green `#16A34A`)
- `ReservedForm.jsx` — buttons: `Assign` · `Close` (red `#DC2626`); inline error if comment empty
- `OccupiedForm.jsx` — buttons: `Reserve` · `Reassign` · `Clear` (grey `#888`)
- `AddDynamicTableDialog.jsx` — title "Extra Table Name" + divider + single input + `Cancel` / `Add` (orange `#F97316`)

### Card interaction (`components/card/TableCard.jsx`)
- Pre-breakfast tap → `useSelectionStore.toggle(code)` (blue border overrides category border)
- Post-breakfast tap → `setDialogOpen(true)` → mounts `<TableDialog>`
- Inline `Clear` bar on `OccupiedCard` → `useClearTable` direct mutation, `e.stopPropagation()` prevents dialog open

### Category management (`components/category/CategoryMultiSelectPanel.jsx`)
- Sticky panel between AppBar and grid, mounts when `selectedCodes.length > 0`
- Tristate checkboxes — per category:
  - `true` if every selected table has it
  - `false` if none have it
  - `"indeterminate"` otherwise
- Toggle → single `POST /api/tables/categories/bulk` with `{codes, category, add}`
- "Clear" link to deselect all
- Auto-hidden after `breakfast_started === true` (gated by HomePage)

### Lifecycle controls (`components/controls/LifecycleButtons.jsx`)
- `<StartBreakfastButton>` (yellow) → `POST /api/app/start-breakfast` + clears selection store
- `<ResetButton>` → opens Radix `<AlertDialog>` with confirm copy: *"All reservations and seated tables will be cleared. Dynamic tables will be removed. **Reports remain intact** — waiting sessions are preserved for analytics."* → `POST /api/app/reset`

### "Add Extra Table" button (`components/controls/AddExtraTableButton.jsx`)
- Full-width dashed-border card, radius 12px, `Plus` + label
- Mounts only when `breakfast_started === true` (filter visibility logic also defers to Phase H — currently treats filters as never-active)
- Placed at bottom of `<TableGrid>`, after the NR section

### Selection store (`store/useSelectionStore.js`)
- Zustand store with `selectedCodes: string[]`
- Actions: `toggle(code)`, `clear()`, `isSelected(code)`
- Cleared on `Start Breakfast` and `Reset`

### Wiring changes
- `App.js` → mounted `<Toaster richColors position="top-right" />` from `@/components/ui/sonner`
- `AppBar.jsx` → renders `StartBreakfastButton` or `ResetButton` based on `appState.breakfast_started`
- `TableGrid.jsx` → appends `<AddExtraTableButton>` after NR section
- `HomePage.jsx` → mounts `<CategoryMultiSelectPanel>` only when `!breakfast_started`
- `OccupiedCard.jsx` → accepts optional `onClearClick` prop on the Clear bar
- `TableCard.jsx` → became interactive button with click router

---

## Pending Work (Next phase)

### Phase H — Search, Filtering, Categories
- Status mode tabs (Not Arrived / Waiting / Seated)
- Search field (expanding mobile, inline desktop)
- Category filter chips (OR logic)
- "Waiting" mode horizontal scroll layout
- "+ Add Extra Table" visibility now reads filter state from these (today only checks `breakfast_started`)
- Promote U-02 (Add Extra Table filter visibility) + U-08 (success toast)
  from DEFERRED → OPEN when kicking off the phase.

### Phase J — Testing & Validation (later)
- Execute the Playwright suite authored in Phase G:
  - `tests/e2e/phase_g_clock.spec.ts`
  - `tests/e2e/phase_g_reload.spec.ts`
  - `tests/e2e/phase_g_two_tab.spec.ts`
- Add frontend unit tests for `useTimerTick`, `useTables`,
  `useTableMutations` per Phase G plan §7.3.

### Deferred follow-ups (not blocking — promote to a CR when scoped)
- **Strip unused LLM deps from `requirements.txt`** (introduced as
  open follow-up by CR-0017, 2026-06-01). `emergentintegrations==0.1.2`
  and the `litellm` wheel sourced from
  `customer-assets.emergentagent.com/internal-asset/library/litellm-1.80.0-py3-none-any.whl`
  cause `pip install -r requirements.txt` to fail with
  `ResolutionImpossible` on this pod's arch — the litellm wheel has no
  matching distribution. `grep -r emergentintegrations /app/backend/`
  returns zero hits, so neither package is actually used by MyGenie
  runtime. Removing both should make `pip install -r requirements.txt`
  succeed in a single shot. Candidate CR-0020. Not done in CR-0017 to
  honour the environment-protection rule about not rewriting deps files
  without explicit owner sign-off.
- **Server clock-skew compensation** (`useServerClockSkew` hook).
  CR-0013a applied a cosmetic floor at zero; proper fix is to fetch
  a server `now` on app bootstrap (e.g. from `/api/healthz` Date
  header or a small `/api/now` endpoint), compute the offset once,
  and subtract it from `Date.now()` in `time.js`. ~10 LOC + 1
  Playwright scenario. Generalises to any future "future-dated"
  timestamp display.
- **`.env.example` committed to repo** (closes latent U-05). Currently
  any rollback / re-clone requires manually recreating `backend/.env`
  and `frontend/.env`.

---

## Important Warnings → moved to `/app/docs/CONSTRAINTS.md`

Runtime invariants previously listed inline here have graduated to the
canonical, append-only `CONSTRAINTS.md` register (entries C-01 through
C-14). The mapping is preserved for historical reference:

| Old warning # | New constraint ID | Topic |
|---|---|---|
| 1 | C-01 | TableService never imports Motor |
| 2 | C-04 | Use `code` not `id` for human labels |
| 3 | C-02, C-07 | Optimistic CC via version + If-Match |
| 4 | C-06 | waiting_sessions append-only across reset |
| 5 | C-13 | Mode tab + search are client-only |
| 6 | C-05 | ensure_utc() for datetime comparisons |
| 7 | C-12 | Categories bypass the provider |
| 8 | C-09 | Admin CRUD excludes is_dynamic / categories |
| 9 | C-08 | Dynamic creation route is /api/tables/dynamic |
| 10 | C-10 | Card chrome colours never change with category |
| 11 | C-02 | Frontend If-Match header on mutations |
| 12 | C-14 | Selection store is client-only |

**For the authoritative, current list, read `/app/docs/CONSTRAINTS.md`.**
This handoff doc no longer duplicates it.

---

## API Endpoint Summary (18 total)

### Table Queries (2)
- `GET /api/tables` — List with filters
- `GET /api/tables/{code}` — Get single

### State Machine Mutators (7)
- `POST /api/tables/{code}/reserve`
- `POST /api/tables/{code}/assign`
- `POST /api/tables/{code}/close`
- `POST /api/tables/{code}/clear`
- `POST /api/tables/{code}/reassign`
- `POST /api/tables/{code}/reserve-from-occupied`
- `POST /api/tables/dynamic` — Hostess dynamic table creation

### Admin CRUD (3) — Phase D'
- `POST /api/tables` — Create permanent table
- `PUT /api/tables/{code}` — Update metadata
- `DELETE /api/tables/{code}` — Delete (with ?force guard)

### Bulk Import (1) — Phase D'
- `POST /api/tables/bulk-import` — CSV/XLSX upload

### Categories (1)
- `POST /api/tables/categories/bulk`

### App State (4)
- `GET /api/app/state`
- `PATCH /api/app/state`
- `POST /api/app/start-breakfast`
- `POST /api/app/reset`

---

## Phase F — Smoke Test Evidence

End-to-end Playwright smoke (run 2026-05-29):

| # | Scenario | Result |
|---|---|---|
| 1 | Pre-breakfast tap toggles selection on R#001/R#003/R#005 | ✅ blue borders + "3 selected" panel shown; no dialog opened |
| 2 | Tick VIP → bulk-apply | ✅ R#001 background becomes `rgb(200, 230, 201)` (VIP green) |
| 3 | Start Breakfast | ✅ panel hidden, Reset btn visible, Add Extra Table btn visible |
| 4 | Post-breakfast tap on R#002 opens dialog | ✅ TableDialog with Reserve + Assign |
| 5 | Reserve form submit (table=12, adult=2, children=1, indoor) | ✅ R#002 → reserved card with Waiting bar |
| 6 | "+ Add Extra Table" with empty input → WC-1 created | ✅ WC-1 card appears in NR section |
| 7 | Reset confirm | ✅ all tables back to available, Start Breakfast btn restored |

All scenarios passed in the preview environment.
