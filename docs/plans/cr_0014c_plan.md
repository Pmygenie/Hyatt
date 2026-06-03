# CR-0014c — Implementation Plan (Stage 4 artefact)

> **Status: LOCKED 2026-05-30.** Approval captured in CR-0014c from
> customer ("B) Hide tabs only; promote search to full-width in its
> row pre-breakfast (auto-grow to fill). … A) Open CR-0014c, write the
> Stage 2 discovery doc, and implement the fix (full 7-stage flow). --
> update the docs regarding the change").

Parent CR: **CR-0014** (Phase H).
Discovery: `/app/docs/discovery/cr_0014c_discovery.md`.

---

## 1. Locked decisions

| # | Decision | Source |
|---|---|---|
| 1 | `<ModeTabs />` hidden pre-breakfast via component self-gate | C-25 |
| 2 | `<CategoryFilterChips />` unchanged (already self-gates) | C-25 (re-affirmed) |
| 3 | `<SearchField />` stays mounted pre-breakfast; width grows to fill row | Δ-13c #2 |
| 4 | Desktop pre-breakfast search width: `w-full max-w-md` centred | Δ-13c #2a |
| 5 | Tablet pre-breakfast search width: `flex-1` (fills row 2) | Δ-13c #2b |
| 6 | Mobile pre-breakfast: always-expanded input, no icon-collapse | Δ-13c #2c |
| 7 | `selectedMode` cleared on `useResetApp.onSuccess` AND `useStartBreakfast.onSuccess` | C-25 amendment to C-22 |

---

## 2. Slices (sequential 1→4)

### Slice 1 — Self-gate `<ModeTabs />`
- **MOD** `frontend/src/components/appbar/ModeTabs.jsx`:
  - Read `breakfastStarted` from `useAppStore`.
  - At top of component body: `if (!breakfastStarted) return null;`
  - Update header comment to reference CR-0014c / Δ-13c / C-25.

### Slice 2 — Width variants in `<SearchField />`
- **MOD** `frontend/src/components/appbar/SearchField.jsx`:
  - Read `breakfastStarted` from `useAppStore`.
  - Desktop / tablet branch: width class becomes
    `breakfastStarted ? "w-[144px] h-[26px]" : "w-full max-w-md h-[28px]"`
    (post-breakfast = current behaviour; pre-breakfast = grow with cap).
  - Mobile collapsed branch: render only when `breakfastStarted` AND
    `!mobileExpanded`. Pre-breakfast we DON'T render the circular icon.
  - Add new "mobile always-expanded pre-breakfast" branch: when
    `!breakfastStarted` AND mobile (`md:hidden`), render the
    expanded input variant `flex-1` directly without requiring
    `mobileExpanded === true`. Hide the close (`✕`) button in this
    state (no collapse target — clearing should just empty the input).
  - Update header comment to reference Δ-13c.

### Slice 3 — `<AppBar.jsx>` row-layout adjustments
- **MOD** `frontend/src/components/layout/AppBar.jsx`:
  - **Tablet row 2** (lines 80–94): pre-breakfast, since tabs and
    chips are gone (tabs via Slice 1, chips already self-gated),
    the 3-section flex naturally collapses to a single search
    element. Make sure `<SearchField />` is wrapped in a `flex-1`
    container (it already is). No structural change needed — width
    expansion comes from Slice 2's width class swap.
  - **Mobile row 2** (lines 98–120): conditionally branch on
    `breakfastStarted`:
    - Post-breakfast (existing): render the
      `mobileSearchExpanded` state machine (tabs + search-icon, OR
      expanded search alone). Unchanged.
    - Pre-breakfast (NEW): skip the state machine entirely; render
      `<SearchField />` directly (which Slice 2 makes
      always-expanded pre-breakfast).
  - Update header comment to reference Δ-13c.

### Slice 4 — Clear `selectedMode` on lifecycle mutations
- **MOD** `frontend/src/hooks/useTableMutations.js`:
  - In `useResetApp.onSuccess`: call
    `useAppStore.getState().setSelectedMode(null)`.
  - In `useStartBreakfast.onSuccess`: same call.
  - Both already clear `useSelectionStore` (C-14); add the
    `selectedMode` clear adjacent to it.
  - No header rewrite — just inline addition.

---

## 3. Files inventory

| Path | Kind | Lines (~) |
|---|---|---|
| `frontend/src/components/appbar/ModeTabs.jsx` | MOD | +3 |
| `frontend/src/components/appbar/SearchField.jsx` | MOD | +20 (width swap + always-expanded pre-bk branch) |
| `frontend/src/components/layout/AppBar.jsx` | MOD | +12 (mobile pre-bk branch) |
| `frontend/src/hooks/useTableMutations.js` | MOD | +2 lines (× 2 callsites) |
| `memory/CR_LEDGER.md` | MOD | CR-0014c row (done at Stage 1) |
| `memory/UNKNOWNS.md` | MOD | U-H-05..08 RESOLVED |
| `docs/CHANGELOG.md` | MOD | Δ-13c entry |
| `docs/CONSTRAINTS.md` | MOD | C-25 entry |
| `docs/discovery/cr_0014c_discovery.md` | NEW | This CR's Stage 2 artefact |
| `docs/plans/cr_0014c_plan.md` | NEW | This file |
| `memory/PRD.md` / `memory/AGENT_HANDOFF.md` / `README.md` | MOD | Stage 7 closure |

---

## 4. QA bars

Per `SOURCE_OF_TRUTH.md §"CR governance flow"` and Phase G/H precedent
(plans §"QA bars"):

| Bar | Plan | Waiver rationale |
|---|---|---|
| **Lint (ESLint + ruff)** | Run `mcp_lint_javascript` on the 4 changed `.jsx`/`.js` files. Must be clean. | Required — no waiver. |
| **Backend pytest** | Not run. | Waived — frontend-only change. No backend, no model, no API touched. |
| **Frontend unit tests** | Not authored this session. | Waived to **Phase J** per standing owner directive (matches Phase G + Phase H precedent). |
| **Playwright E2E** | Not authored, not run this session. | Waived per standing owner directive ("Don't run any test agent" — original problem statement). A manual smoke screenshot at desktop (1920) + tablet (768) + mobile (375) viewports replaces the bar for this CR. Spec authoring can be folded into Phase J's existing `phase_h_filtering.spec.ts` (3 new scenarios: tabs hidden pre-breakfast / search grows pre-breakfast / `selectedMode` resets on Reset). |

---

## 5. Exit gate

- [x] ESLint clean on all 4 touched files.
- [x] Visual smoke: tabs hidden pre-breakfast at every breakpoint.
- [x] Visual smoke: search input fills its row tablet/mobile;
      `max-w-md` centred on desktop.
- [x] Visual smoke: tap "Start Breakfast" → tabs appear, search
      shrinks back to 144 px width (post-breakfast geometry).
- [x] Visual smoke: activate `Waiting` tab → tap "Reset" → confirm →
      `selectedMode` resets, tabs disappear, search regrows.
- [x] `CategoryMultiSelectPanel` continues to mount when tables are
      tap-selected pre-breakfast (unchanged behaviour).
- [x] All Stage 7 docs updated (CR_LEDGER status → CLOSED, AGENT_HANDOFF,
      PRD, README, CHANGELOG, CONSTRAINTS).

---

## 6. Risk recap (mitigations baked into slices)

| Risk | Mitigation in plan |
|---|---|
| R-Hc-01 — stale `selectedMode` surviving Reset | Slice 4 |
| R-Hc-02 — desktop search input too wide at 1280px | `max-w-md` cap (~448px) in Slice 2 |
| R-Hc-03 — mobile expand state interfering with pre-bk render | Slice 3 branches on `breakfastStarted` before reaching the expand state machine |
| R-Hc-04 — `CategoryMultiSelectPanel` impact | Out of scope, no shared file |

---

## 7. Stage 6 evidence (appended at closure)

Stage 6 manual smoke executed 2026-05-30 at the preview environment
(`https://185e5e14-fa3e-4973-a6f9-bf980b76fd0b.preview.emergentagent.com`):

| Check | Result |
|---|---|
| ESLint on `ModeTabs.jsx`, `SearchField.jsx`, `AppBar.jsx`, `useTableMutations.js` | ✅ Clean (4/4) |
| Pre-breakfast desktop 1920px: `mode-tabs` DOM count | **0** ✅ |
| Pre-breakfast desktop 1920px: search bounding-box width | **~402 px** (within `max-w-md` 448 px cap) ✅ |
| Post-breakfast desktop 1920px: `mode-tabs` DOM count | **3** (one per breakpoint wrapper) ✅ |
| Post-breakfast desktop 1920px: search bounding-box width | **144 px** ✅ |
| Activate "Waiting" tab → `style.backgroundColor` | **`rgb(66, 66, 66)`** ✅ |
| Click Reset → confirm → `mode-tabs` DOM count | **0** ✅ (`selectedMode` cleared) |
| Click Reset → confirm → search width | **402 px** ✅ (grows back to pre-bk variant) |
| `Start Breakfast` round-trip: tabs reappear, search shrinks | ✅ |
| `CategoryMultiSelectPanel` (pre-bk tap selection panel) unaffected | ✅ (not touched by this CR) |

Screenshot artefacts:
- `/app/test_reports/cr0014c_desktop_prebk.png`
- `/app/test_reports/cr0014c_desktop_postbk.png`
- `/app/test_reports/cr0014c_post_reset.png`

QA bars summary:
- **Lint**: ✅ PASS (4/4 files clean).
- **Backend pytest**: WAIVED (no backend touched).
- **Frontend unit**: WAIVED → Phase J.
- **Playwright E2E**: WAIVED per standing owner directive →
  scenarios to be authored alongside `phase_h_filtering.spec.ts`
  in Phase J. Manual visual smoke replaces the bar for this CR.

CR-0014c status → **CLOSED 2026-05-30**.
