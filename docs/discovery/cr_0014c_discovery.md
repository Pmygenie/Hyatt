# CR-0014c — Pre-breakfast filter row simplification — Discovery

> Status: **LOCKED 2026-05-30** — Stage 3 approval captured in CR-0014c
> (`memory/CR_LEDGER.md`).

Source CR: **CR-0014c** in `/app/memory/CR_LEDGER.md`.
Parent CR: **CR-0014** (Phase H).
Sibling polish CRs: **CR-0014a**, **CR-0014b**.

---

## 1. Goal (one-liner)

Hide the mode tabs pre-breakfast and let the search field grow to fill
its row, so the AppBar pre-breakfast looks intentional rather than
showing a tiny 144 px search input floating next to an empty-tabs cluster.

---

## 2. Facts (verified against current code at HEAD `c18a2fa`)

1. **`AppBar.jsx` line 26** already reads `breakfastStarted` from the
   store, but only uses it in **two** places:
   - Line 67 — swaps `<StartBreakfastButton />` ↔ `<ResetButton />`.
   - Line 124 — gates the **mobile chips row** (`md:hidden`).
2. **`<ModeTabs />`** is rendered in three places without any gate:
   - Line 52–54 (desktop ≥xl row 1, inline with brand).
   - Line 80–94 (tablet row 2, 3-section flex).
   - Line 98–120 (mobile row 2, alongside collapsed search icon).
3. **`<SearchField />`** is similarly rendered unconditionally at all
   three breakpoints; not gated on `breakfastStarted`.
4. **`<CategoryFilterChips />`** is the only filter control that
   self-gates: line 25 of `CategoryFilterChips.jsx` has
   `if (!breakfastStarted) return null`. Consequence: it already
   disappears pre-breakfast on every breakpoint regardless of the
   wrapper in `AppBar.jsx`. The mobile-row wrapper gate (line 124 of
   `AppBar.jsx`) is therefore defensive but redundant.
5. **Search width** in `SearchField.jsx`:
   - Desktop / tablet input: hard-coded `w-[144px] h-[26px]`
     (line 28). No prop, no breakpoint variant for "expand".
   - Mobile collapsed: 28×28 circular icon `rounded-full` (line 58).
   - Mobile expanded: `flex-1 min-w-0` — already row-filling.
6. **Mobile expand state** lives in `<AppBar>` as `mobileSearchExpanded`
   (line 27) and is passed as `mobileExpanded` + `onToggleMobile` props
   to `<SearchField>`. Reset on `false` by default.
7. **`selectedMode`** persists in Zustand (`useAppStore.selectedMode`)
   per **C-22**. It is **NOT** auto-cleared on `Reset` or on
   `Start Breakfast`. Today this is invisible because the tabs are
   always rendered, so the user can always toggle the active tab off.
   Once tabs are gated, a stale `selectedMode === 'Waiting'` set
   pre-Reset would silently survive into the next breakfast cycle —
   first visible action when tabs remount is that "Waiting" is
   pre-selected.
8. **Existing convention for visibility gating** of phase-specific
   controls already follows two patterns in the codebase:
   - Component-level self-gate (preferred): `CategoryFilterChips.jsx`
     line 25, `AddExtraTableButton.jsx` (early return when
     `!breakfastStarted`).
   - Wrapper-level gate (used for layout containers): mobile chips
     row in `AppBar.jsx` line 124.
9. **`useResetApp`** mutation (in `useTableMutations.js`) and
   `useStartBreakfast` already invalidate `['tables']` and clear
   `useSelectionStore` (per C-14). They do **not** touch
   `useAppStore.selectedMode` today.
10. **Hot reload** is enabled — no supervisor restart needed for the
    three files touched (frontend only, no `.env` / no deps).

---

## 3. Resolved unknowns (this CR)

- **U-H-05** — Should `<ModeTabs />` be hidden pre-breakfast, given
  that no `Reserved`/`Occupied` tables can exist before service starts
  and the three tabs filter on exactly those states?
  **Decision**: YES. Hide via component-level self-gate matching the
  `CategoryFilterChips` precedent.

- **U-H-06** — Should `<SearchField />` ALSO be hidden pre-breakfast,
  or kept visible?
  **Decision**: KEEP VISIBLE. Customer rationale: "in case of category
  hostess can search, it make easy for hostess" — pre-breakfast the
  hostess uses search to find category-tagged tables during the
  pre-service categorisation pass.

- **U-H-07** — How should the search field render pre-breakfast given
  it now sits alone in its row on tablet/mobile?
  **Decision**: Auto-grow to fill the row. Desktop keeps a sensible
  `max-w-md` cap (centred). Tablet `w-full` (fills row 2). Mobile
  renders **always-expanded** pre-breakfast (no icon-collapse
  interaction needed because tabs do not contend for row space).

- **U-H-08** — What happens to `selectedMode` on Reset?
  **Decision**: Reset it to `null`. Hooked into the existing
  `useResetApp` `onSuccess` callback. Symmetrically hooked into
  `useStartBreakfast` `onSuccess` as a defensive cleanup (prevents
  a tab activated while the wrapper was bugged from persisting).

---

## 4. Risks

- **R-Hc-01** — Stale `selectedMode` survives Reset, then becomes
  visible when tabs remount on next breakfast.
  **Mitigation**: clear `selectedMode` in both `useResetApp` and
  `useStartBreakfast` `onSuccess` (decision U-H-08).
- **R-Hc-02** — Desktop pre-breakfast: search input centred in
  `flex-1` between brand and Start-Breakfast button. If we grow it
  to `w-full max-w-md` (~448 px) it competes with right-cluster
  width and may push the lifecycle button off-screen at the lower
  end of the desktop range (1280–1440 px).
  **Mitigation**: cap at `max-w-md` (448 px); brand cluster is
  ~280 px, right cluster (Start-Breakfast + Report) is ~150 px;
  remaining ~852 px at 1280 px viewport easily accommodates a
  448 px input with margin.
- **R-Hc-03** — Mobile: rendering the input always-expanded
  pre-breakfast means `mobileSearchExpanded` state is bypassed.
  If the user then starts breakfast, the icon-collapse interaction
  must resume normal behaviour (collapsed-icon → tap → expand).
  **Mitigation**: tie the always-expanded render to `!breakfastStarted`
  only. Post-breakfast the existing `mobileSearchExpanded` state
  machine takes over unchanged.
- **R-Hc-04** — `CategoryMultiSelectPanel` (the pre-breakfast tristate
  panel that mounts when tables are tap-selected) lives BELOW the
  AppBar. The customer rationale ("hostess searches by category to
  apply category tags") implies the hostess will be typing a code,
  selecting cards, and ticking VIP/Email/Complain checkboxes. The
  panel must still appear above the grid as today. **No impact**
  — `CategoryMultiSelectPanel` is mounted from `HomePage.jsx`, not
  `AppBar.jsx`; this CR doesn't touch it.

---

## 5. Proposed constraints

- **C-25** — Filter controls (`ModeTabs`, `CategoryFilterChips`)
  follow a **component-level self-gate** on `appState.breakfast_started`.
  `SearchField` is the only filter control that remains mounted
  pre-breakfast (per customer rationale U-H-06). Wrappers in
  `AppBar.jsx` MAY also gate redundantly, but the canonical gate is
  inside each component.

- **(amends C-22)** — Add: `selectedMode` is cleared to `null` in
  `useResetApp.onSuccess` and `useStartBreakfast.onSuccess`. C-22 itself
  is unchanged in spirit (still client-only, no reload persistence).

---

## 6. Code archaeology

| File | Lines | Why looked |
|---|---|---|
| `frontend/src/components/layout/AppBar.jsx` | 1–136 | Confirm all 3 `<ModeTabs />` mount points lack gates. |
| `frontend/src/components/appbar/ModeTabs.jsx` | 1–50 | Confirm no `breakfastStarted` check inside; only `selectedMode` consumed. |
| `frontend/src/components/appbar/SearchField.jsx` | 1–103 | Hard-coded `w-[144px]` confirmed; mobile expand state hoisted to AppBar. |
| `frontend/src/components/appbar/CategoryFilterChips.jsx` | 1–61 | `if (!breakfastStarted) return null` precedent at line 25. |
| `frontend/src/store/useAppStore.js` | 1–85 | `selectedMode` default `null`, setter `setSelectedMode`. No auto-clear hook. |
| `frontend/src/hooks/useTableMutations.js` | (view on impl) | Existing `useResetApp` / `useStartBreakfast` mutations to extend `onSuccess`. |

---

## 7. Discovery checklist

- [x] All current renders of `<ModeTabs />` identified.
- [x] Self-gate precedent in `CategoryFilterChips` reviewed.
- [x] Search width touchpoints catalogued.
- [x] `selectedMode` lifecycle traced.
- [x] No backend impact (frontend-only, no API changes, no schema).
- [x] No new pixel-art / icon assets required.
- [x] Mobile expand-state interaction with new always-expanded
      pre-breakfast render reasoned about.

---

## 8. Suggested slices (deferred to plan)

1. Self-gate `<ModeTabs />`.
2. Make `<SearchField />` breakfast-state-aware width.
3. Wire `<AppBar>` mobile row to skip icon-collapse pre-breakfast.
4. Clear `selectedMode` in mutation `onSuccess` callbacks.

(Detailed slice plan → `/app/docs/plans/cr_0014c_plan.md`.)

---

## 9. Stage 3 entry criteria

- [x] Facts complete.
- [x] Unknowns explicitly resolved (U-H-05 .. U-H-08).
- [x] Constraints proposed (C-25; amendment to C-22 noted).
- [x] Risks enumerated with mitigations.
- [x] Owner approval captured verbatim in `CR_LEDGER.md`.

**Decision lock (Stage 3, 2026-05-30 by customer):**

> "B) Hide tabs only; promote search to full-width in its row
> pre-breakfast (auto-grow to fill)."
>
> "A) Open CR-0014c, write the Stage 2 discovery doc, and implement
> the fix (full 7-stage flow). -- update the docs regarding the
> change."

Stage 4 (Planning) → see `/app/docs/plans/cr_0014c_plan.md`.
