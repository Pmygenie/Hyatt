# Phase G — Implementation Plan (Stage 4 artefact)

> **Status: DRAFT — gated on Stage 3 owner approval.**
>
> Per Q2 (mandatory by owner, decided 2026-05-29), the agent MUST call
> `ask_human` to capture owner sign-off on locked decisions before this
> plan can graduate from DRAFT to LOCKED.
>
> Source CR: **CR-0010** in `/app/memory/CR_LEDGER.md`.

---

## 1. Source artefacts

| Artefact | Status |
|---|---|
| Discovery doc — `/app/docs/discovery/phase_g_discovery.md` | DRAFT |
| CHANGELOG Δ-08 (Phase G timer & polling strategy) | NOT YET WRITTEN — pending Stage 3 |
| CR ledger row CR-0010 | DISCOVERY status |
| Strategy reference — `docs/16_realtime_timer_strategy.md` | LOCKED (Phase A artefact) |
| Unknowns (`/app/memory/UNKNOWNS.md`) | U-03 + U-G-01..06 OPEN |

---

## 2. Locked decisions summary

> **DRAFT — these will be filled in once Stage 3 closes the unknowns.**

| Decision | Source | Status |
|---|---|---|
| Polling interval = 10s, configurable via `REACT_APP_POLL_INTERVAL_MS` (default 10000) | U-G-01 | PROPOSED |
| Polling pauses when `document.visibilityState === 'hidden'` | U-G-02 | PROPOSED |
| Tick lives in Zustand store (per doc 16 §3.2) | U-G-03 | PROPOSED |
| No "last refreshed" badge in AppBar (silent refresh) | U-G-04 | PROPOSED |
| Reconcile on mount via TanStack Query `staleTime: 0` on `useTables` | U-G-05 | PROPOSED |
| Polling pauses while ANY mutation is in flight | U-G-06 + U-03 | PROPOSED |

(Update each row to LOCKED + add Δ-08 reference once owner approves.)

---

## 3. Slice list (PR-sized)

| # | Slice | Files (new / modified) | Exit criteria |
|---|---|---|---|
| 1 | **Tick infrastructure** | NEW: `frontend/src/hooks/useTimerTick.js`<br>MOD: `frontend/src/store/useAppStore.js` (+ `tick` field, `bumpTick()`)<br>MOD: `frontend/src/pages/HomePage.jsx` (mount tick) | • Tick increments every 1s in React DevTools<br>• Tick pauses when tab hidden, resumes on focus<br>• No re-renders to non-timer cards |
| 2 | **10s polling on tables** | MOD: `frontend/src/hooks/useTables.js` (+ `refetchInterval`, `refetchOnWindowFocus`) | • Network panel shows `GET /api/tables` every 10s<br>• Window focus triggers immediate refetch<br>• Configurable via env var |
| 3 | **Card timer wire-up** | MOD: `frontend/src/components/card/ReservedCard.jsx` (+ tick selector to `useMemo` deps)<br>MOD: `frontend/src/components/card/OccupiedCard.jsx` (same) | • Reserve a table → waiting time visibly increments<br>• Assign a table → elapsed time visibly increments |
| 4 | **Mutation-aware poll pause** | MOD: `frontend/src/hooks/useTableMutations.js` (mutation observer)<br>MOD: `frontend/src/hooks/useTables.js` (consumes pause flag) | • Open dialog while typing → no `GET /api/tables` mid-mutation<br>• Mutation completes → polling resumes |
| 5 | **Playwright E2E suite** | NEW: `tests/e2e/phase_g_clock.spec.ts`<br>NEW: `tests/e2e/phase_g_reload.spec.ts`<br>NEW: `tests/e2e/phase_g_two_tab.spec.ts` | • Doc 16 §8 scenarios all pass deterministically |

Slices 1 → 4 are **strictly sequential** (each depends on the previous).
Slice 5 can run in parallel with slice 4.

---

## 4. File map

### New files (5)

| Path | Purpose |
|---|---|
| `frontend/src/hooks/useTimerTick.js` | Global 1s `setInterval` + `visibilitychange` handler |
| `tests/e2e/phase_g_clock.spec.ts` | Clock-advance test (60s → "1 Min 0s") |
| `tests/e2e/phase_g_reload.spec.ts` | Persistence-on-reload test |
| `tests/e2e/phase_g_two_tab.spec.ts` | 10s sync between two browser contexts |
| (CHANGELOG Δ-08 entry) | Stage 3 output — written before Stage 4 starts |

### Modified files (5)

| Path | Change |
|---|---|
| `frontend/src/store/useAppStore.js` | + `tick: number`, `bumpTick: () => void` |
| `frontend/src/hooks/useTables.js` | + `refetchInterval`, `refetchOnWindowFocus`, pause-on-mutation |
| `frontend/src/hooks/useTableMutations.js` | Expose `isAnyMutationPending` for poll pause |
| `frontend/src/components/card/ReservedCard.jsx` | `tick` in `useMemo` deps |
| `frontend/src/components/card/OccupiedCard.jsx` | `tick` in `useMemo` deps |
| `frontend/src/pages/HomePage.jsx` | Mount `useTimerTick()` |

### Removed files

None.

---

## 5. Dependency order + parallelisability

```
Slice 1 (tick infra)  ─┐
                       ├─►  Slice 3 (cards consume tick)  ─┐
Slice 2 (polling)     ─┘                                  ├─►  Slice 5 (E2E)
                                                          │
Slice 4 (poll pause) ─────────────────────────────────────┘
```

- Slices 1 + 2 are independent, can be developed in parallel
- Slice 3 needs slice 1
- Slice 4 needs slice 2
- Slice 5 needs slices 3 + 4

---

## 6. Risk register snapshot

From `phase_g_discovery.md` §5:

| ID | Risk | Mitigation in this plan |
|---|---|---|
| R-G-01 | Browser tab throttling of `setInterval` | Slice 1 includes `visibilitychange` handler — recompute on focus |
| R-G-02 | Poll churn during long-form mutation | Slice 4 — poll pause while `isAnyMutationPending` |
| R-G-03 | Double-fire on focus + interval | Slice 2 — set `refetchOnWindowFocus: 'always'` only, rely on interval for steady-state |

These risks must be re-checked at Stage 6 QA.

---

## 7. Test plan (Stage 6 minimum bar — Q3a)

Every plan doc MUST cover all four bars per
`/app/docs/plans/README.md` "Required minimum".

### 7.1 Lint
- `npx eslint /app/frontend/src` clean
- `ruff /app/backend/` clean (no backend changes expected, but run anyway)

### 7.2 Backend pytest
- All 18 existing tests must continue to pass
- No new backend tests required (Phase G is frontend-only)
- Waiver: backend test additions are not required because Phase G ships
  zero backend changes. Documented here per §7 rules.

### 7.3 Frontend unit
- `useTimerTick.js` — assert `setInterval` is registered on mount,
  cleared on unmount, paused on visibility hidden
- `useAppStore.js` — assert `bumpTick()` increments and only the `tick`
  selector slice fires
- `useTables.js` — assert `refetchInterval` is set to env value or 10000
- `useTableMutations.js` — assert `isAnyMutationPending` reflects state

### 7.4 Playwright E2E
- `phase_g_clock.spec.ts` — `page.clock.install()`, advance 60s,
  assert visible string
- `phase_g_reload.spec.ts` — reserve, reload, assert timer continues
- `phase_g_two_tab.spec.ts` — two browser contexts, assign in one,
  assert other reflects within 12s

---

## 8. Stage 5 → 6 → 7 exit criteria

### Stage 5 (Implementation) → 6 (QA) gate
- All 5 slices merged
- Local smoke (manual): start breakfast, reserve a table, watch waiting
  time tick up; reload page, watch it continue
- Lint clean

### Stage 6 (QA) → 7 (Closure) gate
- All 4 test bars green (lint + pytest + frontend unit + Playwright E2E)
- No regressions in `tests/e2e/phase_f_*` suite (when authored)
- Performance bench: 177 cards, tick rate, no jank > 16ms / frame

### Stage 7 (Closure) outputs
- `AGENT_HANDOFF.md` rewritten — Phase G complete, Phase H next
- `PRD.md` — Phase G entry added; backlog ticked
- `README.md` — phase status table updated
- `docs/18_phased_migration_roadmap.md` — Phase G marked ✅ COMPLETE
- `CR_LEDGER.md` — CR-0010 status → CLOSED with closure timestamp

---

## Stage 3 owner approval — REQUIRED before this plan locks

Per Q2a, the agent must capture owner sign-off via `ask_human` and
record the response in CR-0010's `Approval comments` field. This plan
remains in DRAFT until that happens.

> **Approval prompt (proposed for Stage 3 → 4 gate)**:
>
> > "Phase G locked decisions:
> > 1. Polling interval = 10s, env-configurable
> > 2. Pause polling when tab hidden
> > 3. Tick lives in Zustand store
> > 4. No 'last refreshed' badge
> > 5. `staleTime: 0` reconcile on mount
> > 6. Pause polling while any mutation is in flight
> >
> > Approve to proceed to Stage 4 implementation, or push back?"
