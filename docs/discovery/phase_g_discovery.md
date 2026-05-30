# Phase G — Discovery & Analysis

> **Stage 2 artefact.** Produced **before** any spec freeze or code.
> Captures three things: facts, unknowns, and constraints discovered while
> investigating Phase G's scope.
>
> Once Stage 3 (Decision & Spec Freeze) closes the open items, this doc
> becomes the historical record of what was investigated.
>
> Status: **LOCKED 2026-05-30** — Stage 3 approval captured (CR-0010).

---

## 1. Phase G scope (per `docs/18_phased_migration_roadmap.md`)

**Goal**: client-side timers + 10s REST polling, matching Flutter's per-card
elapsed string behaviour. No WebSockets in v1 (per doc 16 §1).

Deliverables:
- `<TimerProvider>` (or hook) with 1s `setInterval` bumping a global tick
- 10s polling on `useTables` via TanStack Query `refetchInterval`
- Per-card elapsed string derivation from absolute `reservation_time` /
  `occupied_time` ISO strings
- Re-render isolation (only timer-bearing cards refresh per tick)

---

## 2. Facts log (verified-true assertions)

| # | Fact | Evidence |
|---|---|---|
| F-G-01 | Backend already returns ISO-8601 UTC for `reservation_time`, `occupied_time`, `waiting_start_time` | `backend/models/tables.py` + JSON sample in `docs/15_api_blueprint.md` |
| F-G-02 | Frontend Zustand store keeps tables keyed by `code` (`useAppStore.tables[code]`) | `frontend/src/store/useAppStore.js` |
| F-G-03 | TanStack Query is wired in `index.js` with default options; current `useTables` does NOT specify `refetchInterval` | `frontend/src/hooks/useTables.js`, `frontend/src/index.js` |
| F-G-04 | `time.js` already exports `formatElapsedMin`, `formatWaiting`, `formatClockTime` from Phase E | `frontend/src/utils/time.js` |
| F-G-05 | Cards memoise their elapsed string with `useMemo`, but no dependency triggers a recompute today (no tick exists) | `frontend/src/components/card/{Reserved,Occupied}Card.jsx` |
| F-G-06 | Strategy doc 16 §3 specifies the exact pattern (one `setInterval(1000)` + global tick + selector subscription) | `docs/16_realtime_timer_strategy.md` |
| F-G-07 | Doc 16 §3.2 example uses `tick` from `useAppStore` selector — but the current store has no `tick` field | `frontend/src/store/useAppStore.js` (verified absence) |
| F-G-08 | Doc 16 §8 specifies 3 Playwright tests: clock advance, page reload persistence, two-tab sync | `docs/16_realtime_timer_strategy.md` |
| F-G-09 | Backend has no `If-Modified-Since` / 304 support today (mentioned only as a future fallback in §5) | `backend/routers/tables.py` |
| F-G-10 | `waiting_sessions` collection (write paths only) is updated by service layer on transitions; no read path exists yet (Phase I — reports) | `backend/services/tables_service.py` |

---

## 3. Unknowns log (open questions)

| # | Question | Routes to |
|---|---|---|
| **U-03** (already in `/app/memory/UNKNOWNS.md`) | Two-tab / two-device behaviour during polling for a stale optimistic state — queue, drop, or merge? | Stage 3 decision |
| U-G-01 | Should the 10s polling interval come from `process.env.REACT_APP_POLL_INTERVAL_MS` (per doc 16 §3.4) or be hard-coded? | Stage 3 decision |
| U-G-02 | Should we pause polling when the document is hidden (`document.visibilityState === 'hidden'`) to save bandwidth? TanStack Query's `refetchOnWindowFocus` + `refetchInterval` interact here. | Stage 3 decision |
| U-G-03 | Where should the 1s tick live — global Zustand state, a React Context, or a hook with `useSyncExternalStore`? Doc 16 says Zustand; need to confirm performance under 177-card render. | Stage 3 decision |
| U-G-04 | Do we need to expose a "last refreshed" timestamp in the AppBar (small UX cue), or is silent refresh sufficient? | Stage 3 decision |
| U-G-05 | Should reconcile-on-mount happen via TanStack Query `staleTime: 0` or via explicit `invalidateQueries` on `<HomePage>` mount? | Stage 3 decision |
| U-G-06 | When a poll lands and a mutation is in-flight, what's the merge strategy? | Stage 3 decision (overlaps U-03) |

---

## 4. Constraints discovered (proposed for `CONSTRAINTS.md`)

| # | Proposed constraint | Category | Severity |
|---|---|---|---|
| **C-G-prop-01** | Server is the **start-time authority**; client never invents `reservation_time` / `occupied_time` for display. Per doc 16 §2. | data | high |
| **C-G-prop-02** | `setInterval(1000)` may bump the tick at most once per second; missed ticks (tab throttled) are acceptable — no catch-up loop. | architectural | low |
| **C-G-prop-03** | Cards subscribe to their own `tables[code]` slice + the global `tick` selector. They MUST NOT subscribe to the entire `tables` map. | architectural | medium (perf) |
| **C-G-prop-04** | Polling MUST be paused when there are zero timer-bearing cards (status ∈ {available} only) AND no mutations in flight. Tunable. | contract | low |

These graduate to `CONSTRAINTS.md` once Stage 3 approves them.

---

## 5. Risks discovered (additions to `docs/11_migration_risks.md`)

| # | Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|---|
| R-G-01 | Browser tab throttling — modern browsers throttle `setInterval` in background tabs to as long as 1 minute. Cards may show stale times for up to a minute when tab regains focus. | high | low | Run a "force re-tick on visibility-change" effect; recompute all timers on tab focus. |
| R-G-02 | 10s poll churn during a long-running mutation modal — user opens dialog, types for 30s, three polls happen meanwhile, on submit the optimistic update may race with the poll's reconciliation. | medium | medium | Pause polling while any mutation is in flight (see U-G-06). |
| R-G-03 | TanStack Query `refetchOnWindowFocus` + `refetchInterval` can double-fire on focus. | low | low | Set `refetchOnWindowFocus: 'always'` only, rely on `refetchInterval` for steady-state. |

---

## 6. Code archaeology — what already exists vs. what's missing

| Component | Today | Phase G needs |
|---|---|---|
| `useAppStore` | tables map, appState — **no tick field** | Add `tick: number` + `bumpTick()` |
| `useTables` | TanStack Query, no refetch interval | Add `refetchInterval: 10_000`, `refetchOnWindowFocus: true` |
| `ReservedCard`, `OccupiedCard` | `useMemo` on `reservation_time` / `occupied_time` | Add `tick` to dependency array |
| `time.js` | Has formatters | No change needed |
| New file | — | `hooks/useTimerTick.js` — mounts global setInterval on `<HomePage>` |
| `HomePage.jsx` | Mounts queries | Mount `useTimerTick()` |

---

## 7. Discovery checklist (for the agent executing Phase G)

- [x] Read doc 16 (timer strategy) end-to-end
- [x] Verify `time.js` formatter signatures
- [x] Confirm `useAppStore` shape doesn't already have a tick
- [x] Confirm TanStack Query default options
- [ ] Decide: env var or constant for poll interval (U-G-01)
- [ ] Decide: pause-on-hidden behaviour (U-G-02)
- [ ] Decide: where the tick lives (U-G-03)
- [ ] Decide: optimistic-mutation + poll merge strategy (U-03 / U-G-06)
- [ ] Run a 177-card render perf bench BEFORE adding tick — establishes baseline
- [ ] Check whether mobile Safari throttles `setInterval` more aggressively (R-G-01)

---

## 8. Suggested implementation slices (deferred — written in Stage 4)

> **Do not implement from this section yet.** Stage 4 (Planning) will lock
> these into PR-sized increments after Stage 3 closes the unknowns.

| # | Slice | Files | Exit criteria |
|---|---|---|---|
| 1 | Tick + visibility-aware setInterval | `useAppStore.js` (add `tick`), new `hooks/useTimerTick.js`, `HomePage.jsx` | tick increments visible in React DevTools; pauses on tab hidden |
| 2 | Polling on `useTables` | `hooks/useTables.js` | network tab shows 10s GET cadence |
| 3 | Card `useMemo` deps include `tick` | `ReservedCard.jsx`, `OccupiedCard.jsx` | Reserve a table; observe waiting time tick up live |
| 4 | Mutation-aware poll pause | `hooks/useTableMutations.js` (mutation observer) | Open dialog mid-mutation; verify no concurrent `GET /api/tables` |
| 5 | Playwright E2E (3 scenarios from doc 16 §8) | `tests/e2e/phase_g_*.spec.ts` | All 3 pass deterministically |

---

## 9. Stage 3 entry criteria (when this doc is "done")

This discovery doc graduates to Stage 3 (Decision & Spec Freeze) when:

- Every U-G-NN row has either an answer or a deferral-with-reason.
- Every C-G-prop-NN row has been accepted, rejected, or modified.
- The customer (or product owner) has signed off on §8's slice list.

At that point: append `Δ-08 — Phase G timer & polling strategy` to
`CHANGELOG.md`, promote constraints to `CONSTRAINTS.md`, and Phase G
implementation begins.
