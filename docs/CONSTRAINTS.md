# Constraints — Runtime Invariants

> **Append-only register of runtime invariants** the codebase must respect.
> Every constraint here is a "thing that must remain true" — violating it
> breaks something subtle that may not surface in tests.
>
> This file replaces the ad-hoc "Important Warnings" section that previously
> grew inside `AGENT_HANDOFF.md`. AGENT_HANDOFF now references this file
> for the latest list.
>
> Owner: any agent during Stage 2 (Discovery & Analysis) or Stage 3
> (Decision & Spec Freeze).
> Closure rule: never delete; mark `SUPERSEDED` and link the replacement.

---

## Format

```
### C-NN — <one-line invariant>

| Field | Value |
|---|---|
| Category | architectural / data / routing / visual / security / contract |
| Phase added | A / B / C / ... |
| Source | CHANGELOG Δ-NN  /  Δ refinement  /  code-archaeology  /  customer |
| Severity | high (silent corruption) / medium (UX glitch) / low (cosmetic) |
| Test? | unit / integration / e2e / manual / NONE |
```

Severity reflects what happens if the invariant is broken without the
team noticing. **High** = silent data corruption or contract break.
**Medium** = wrong UX visible to user. **Low** = cosmetic only.

---

## Architectural invariants

### C-01 — `TableService` MUST never import Motor directly

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | D |
| Source | CHANGELOG Δ-01 (dual-mode architecture) |
| Severity | high |
| Test? | NONE today (suggested: import-graph linter check) |
| Statement | `backend/services/tables_service.py` and any service-layer code talks **only** to `TableProvider`. Motor (`motor.motor_asyncio`) imports are confined to `backend/repositories/` and `backend/providers/local_provider.py`. |
| Why it matters | Allows `APIProvider` (future POS integration) to slot in without touching service-layer code. |

### C-02 — Frontend mutations MUST send `If-Match: <version>` header

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | F |
| Source | CHANGELOG Δ-06 |
| Severity | high (lost-update bug otherwise) |
| Test? | unit (api/mutations.js) — none today |
| Statement | Every state-machine mutation hits the API with `If-Match` carrying the table's current `version`. On 409, frontend toasts and invalidates `['tables']`. |
| Why it matters | Optimistic concurrency control is the only safety net against multi-tab / multi-device clobbering. |

### C-03 — `TableService` is the only layer allowed to mutate state-machine fields

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | D |
| Source | code-archaeology |
| Severity | high |
| Test? | NONE |
| Statement | Routers MUST NOT call repositories directly for state-machine fields (`status`, `version`, `reservation_time`, `occupied_time`, `waiting_start_time`). Categories bypass this rule (see C-12). |

---

## Data invariants

### C-04 — Use `code` (not `id`) for human-facing labels

| Field | Value |
|---|---|
| Category | data |
| Phase added | C |
| Source | code-archaeology |
| Severity | medium |
| Test? | NONE |
| Statement | Tables have both an internal `id` (Mongo `_id`) and a human label `code` (e.g. `R#012`, `WC-1`). All UI rendering, log lines, and error messages MUST use `code`. APIs accept `code` in path params. |

### C-05 — `datetime` comparisons MUST use `ensure_utc()`

| Field | Value |
|---|---|
| Category | data |
| Phase added | C |
| Source | code-archaeology |
| Severity | high |
| Test? | unit (test_utils_time.py) |
| Statement | Mongo returns naive datetimes in some driver paths. Always call `ensure_utc(dt)` before comparing with `now_utc()`. Never use `datetime.utcnow()`; always `datetime.now(timezone.utc)`. |

### C-06 — `waiting_sessions` collection is append-only and survives `Reset`

| Field | Value |
|---|---|
| Category | data |
| Phase added | C |
| Source | CHANGELOG IF-01 |
| Severity | high |
| Test? | integration (test_reset.py) |
| Statement | `POST /api/app/reset` MUST NOT delete `waiting_sessions`. Reports rely on the full historical record. Reset clears `tables.status`, `tables.categories`, dynamic tables, and `app_state` flags only. |

### C-07 — Optimistic concurrency: `version` is incremented on every mutation

| Field | Value |
|---|---|
| Category | data |
| Phase added | D |
| Source | code-archaeology |
| Severity | high |
| Test? | integration |
| Statement | Service layer increments `version` on every successful mutation. Repository's `find_one_and_update` filter MUST include `{version: <client-version>}`; 0 matched docs → 409. |

---

## Routing invariants

### C-08 — Dynamic table creation route is `POST /api/tables/dynamic`, NOT `POST /api/tables`

| Field | Value |
|---|---|
| Category | routing |
| Phase added | D' |
| Source | CHANGELOG Δ-02 refinement |
| Severity | high |
| Test? | integration |
| Statement | `POST /api/tables` is admin CRUD for permanent floor-plan tables (`is_dynamic=false` always). `POST /api/tables/dynamic` is hostess-side creation (`is_dynamic=true`). Mixing the two corrupts admin imports. |

### C-09 — Admin CRUD payloads exclude `is_dynamic` and `categories`

| Field | Value |
|---|---|
| Category | routing |
| Phase added | D' |
| Source | CHANGELOG Δ-02 refinement |
| Severity | medium |
| Test? | integration |
| Statement | `POST /api/tables`, `PUT /api/tables/{code}`, and `POST /api/tables/bulk-import` MUST NOT accept `is_dynamic` or `categories`. Both have separate write paths (`/dynamic` and `/categories/bulk` respectively). |

---

## Visual invariants

### C-10 — Card chrome colours NEVER change with category

| Field | Value |
|---|---|
| Category | visual |
| Phase added | E |
| Source | CHANGELOG Δ-04 |
| Severity | medium |
| Test? | NONE today (suggested: Playwright visual regression) |
| Statement | Locked colours: badge `#D0D0D0` · "+" icon `#BDBDBD` · all text `#424242` · "Waiting" bar `#000` · "Clear" bar `#888`. Only **card background** and **card border** tint with the dominant category. Full spec: `docs/22_card_design_spec.md`. |

### C-11 — Selection border (blue `#2196F3`) overrides category border

| Field | Value |
|---|---|
| Category | visual |
| Phase added | F |
| Source | CHANGELOG Δ-07 |
| Severity | low |
| Test? | NONE |
| Statement | When a card is selected (pre-breakfast tap), the border colour is `#2196F3`, regardless of the dominant category's border colour. Background tint is preserved. |

---

## Contract invariants

### C-12 — Categories bypass the provider layer (direct repo)

| Field | Value |
|---|---|
| Category | contract |
| Phase added | D |
| Source | code-archaeology |
| Severity | medium |
| Test? | NONE |
| Statement | `POST /api/tables/categories/bulk` writes via `tables_repo` directly without going through `TableProvider`. Rationale: categories are session metadata, not state-machine transitions. This is an exception to C-03. |

### C-13 — Mode tab + search query are client-only state

| Field | Value |
|---|---|
| Category | contract |
| Phase added | E |
| Source | code-archaeology |
| Severity | low |
| Test? | NONE |
| Statement | UI filter state (status mode, search query, category filter chips — Phase H) lives ONLY in client state. The backend is never asked to filter; filtering happens against the local store. Polling refreshes the unfiltered list. |

### C-14 — Selection store is client-only and cleared on `Start Breakfast` + `Reset`

| Field | Value |
|---|---|
| Category | contract |
| Phase added | F |
| Source | CHANGELOG Δ-07 |
| Severity | low |
| Test? | manual |
| Statement | `useSelectionStore.selectedCodes` is local-only Zustand state. Lifecycle mutations (`useStartBreakfast`, `useResetApp`) explicitly call `clear()` on success. Backend `app_state.selected_tables` is NOT synced (see UNKNOWNS U-01). |

### C-15 — Server is the start-time authority; client never invents timestamps

| Field | Value |
|---|---|
| Category | data |
| Phase added | G |
| Source | CHANGELOG Δ-11 |
| Severity | high |
| Test? | NONE (suggested: Playwright reload-persistence test) |
| Statement | `reservation_time`, `occupied_time`, `waiting_start_time` are ISO-8601 UTC strings written by the backend service layer. The client reads them and derives display strings via `time.js` formatters; it MUST NOT compute or override these timestamps for display. Source: doc 16 §2. |
| Why it matters | Two-tab / two-device sync correctness — drifted client clocks would show divergent elapsed times. |

### C-16 — `setInterval(1000)` tick: at-most-once-per-second, no catch-up

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | G |
| Source | CHANGELOG Δ-11 |
| Severity | low |
| Test? | unit (useTimerTick.test.js — future) |
| Statement | The global `setInterval(1000)` bumps `useAppStore.tick` at most once per real second. Browser throttling (background tabs) may skip ticks — this is acceptable; a `visibilitychange` handler force-bumps the tick on focus instead of looping a catch-up. |
| Why it matters | Catch-up loops would burn CPU on tab re-focus with no visual benefit (the formatters read absolute timestamps anyway). |

### C-17 — Cards subscribe to their own slice + global `tick` only, never the entire `tables` map

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | G |
| Source | CHANGELOG Δ-11 |
| Severity | medium |
| Test? | NONE (suggested: render-count benchmark at 177 cards) |
| Statement | `ReservedCard` and `OccupiedCard` MUST select via `useAppStore((s) => s.tick)` and consume the `table` prop passed from the parent grid. They MUST NOT call `useAppStore((s) => s.tables)` (subscribes the card to every table change). |
| Why it matters | At 177 cards, a full-map subscription would re-render every card on every poll reconcile, causing visible jank. |

### C-18 — Polling pauses while any state-mutating request is in flight

| Field | Value |
|---|---|
| Category | contract |
| Phase added | G |
| Source | CHANGELOG Δ-11 |
| Severity | medium |
| Test? | unit (useTables.test.js — future) + Playwright (mutation-mid-poll spec) |
| Statement | `useTables` consumes `useIsAnyMutationPending()` (from `@tanstack/react-query`'s `useIsMutating`). When any mutation is pending, `refetchInterval` returns `false` (poll paused) and `refetchOnWindowFocus` is suppressed. Polling resumes on next mutation settle (success or error). |
| Why it matters | Closes U-03 + U-G-06: a poll landing mid-mutation could clobber an optimistic update or fight with the in-flight write. |

### C-19 — All API `datetime` fields are tz-aware ISO-8601 with explicit offset

| Field | Value |
|---|---|
| Category | contract |
| Phase added | G+ (CR-0013 hotfix) |
| Source | CHANGELOG Δ-12 |
| Severity | high |
| Test? | backend unit (asserts `+00:00` substring in response JSON) + Playwright (`/^\d{1,2}s$/` after reserve, not `/3\d\d Min/`) |
| Statement | Every `datetime` field emitted by the API (`waiting_start_time`, `occupied_time`, `reservation_time`, `created_at`, `updated_at`) MUST carry an explicit UTC offset — either `Z` or `+00:00`. Naïve ISO strings are a contract violation. The fix lives in `TableDoc` (and peers) via Pydantic `field_validator` that re-attaches `tzinfo=UTC` to naïve datetimes read from MongoDB, so the default Pydantic JSON serialiser emits `.isoformat()` with offset. |
| Why it matters | JavaScript `new Date("2026-05-30T08:46:09")` parses naïve ISO as **local time**. For a viewer in IST (UTC+5:30), this introduces a constant 5h30m delta on every elapsed-time computation. Generalises to every non-UTC timezone. C-19 enforces the missing dialect contract that C-15 silently assumed. |

### C-20 — Server emits ISO instants only; never pre-formatted display strings

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | G+ (CR-0013 hotfix) |
| Source | CHANGELOG Δ-12 |
| Severity | medium |
| Test? | backend unit (`reservation_time` response key is ISO, not `"H:MM AM"`) |
| Statement | The backend does NOT format timestamps for display. `reservation_time`, `occupied_time`, `waiting_start_time` are emitted as ISO instants. Display formatting (`"2:17 PM"`, `"13s"`, `"330 Min"`) is the **client's** responsibility, so it always reflects the viewer's locale + timezone. The `_format_clock_time()` helper is permanently removed from `services/tables_service.py`. |
| Why it matters | Pre-formatted server strings (a) embed the server's wall-clock TZ into the wire format, breaking multi-TZ deployments; (b) cost a wire-level renegotiation whenever locale rules change; (c) made bug CR-0013 #1 invisible until a viewer in a non-UTC TZ tried the app. |

### C-21 — Search matches table `code` only (Flutter parity)

| Field | Value |
|---|---|
| Category | contract |
| Phase added | H |
| Source | CHANGELOG Δ-13 |
| Severity | medium |
| Test? | Playwright (`phase_h_filtering.spec.ts` scenarios 2 + 3) |
| Statement | The search predicate in `useFilteredTables` operates over table `code` (or `id`) only. It MUST NOT consult `table_number` or `comments`, despite the historical README suggesting otherwise. Match logic: `formatRoomId(code).includes(formatRoomId(query))` OR `code.toLowerCase().includes(query.toLowerCase())`. Source: doc 06 §3.3. |
| Why it matters | Preserves exact Flutter behaviour for the migration. Extending search to other fields is a separate Δ in a later phase, not a quiet drift. |

### C-22 — `selectedMode` and `searchQuery` are client-only state

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | H |
| Source | CHANGELOG Δ-13 |
| Severity | low |
| Test? | manual (reload-clears check) |
| Statement | `useAppStore.selectedMode` and `useAppStore.searchQuery` are Zustand-only fields, never round-tripped to the backend, never persisted across reloads. Default to `null` and `''` respectively on every mount. Only `app_state.active_category_filters` is server-persisted (already since Phase D). |
| Why it matters | Mirrors Flutter `selectedMode` semantics (doc 06 §2.5). Avoids unnecessary backend writes for transient UI state. |

### C-23 — `Waiting` mode sort uses raw `waiting_start_time` ASC

| Field | Value |
|---|---|
| Category | architectural |
| Phase added | H |
| Source | CHANGELOG Δ-13 |
| Severity | medium |
| Test? | Playwright (`phase_h_filtering.spec.ts` scenario 4) |
| Statement | The sort comparator for `Waiting` mode in `useFilteredTables` MUST use the raw `waiting_start_time` field, sorted ASCENDING (oldest first → longest waiting → leftmost). It MUST NOT compute `Date.now() - waiting_start_time` because that mixes client + server clocks (see CR-0013a). |
| Why it matters | Skew-immune. Avoids resurrecting the CR-0013a bug shape in sort ordering. Same display result as elapsed-seconds DESC, but pure server-clock math. |

### C-24 — "All" mode sort: (statusPriority, extractNumber) within each section

| Field | Value |
|---|---|
| Category | contract |
| Phase added | H |
| Source | CHANGELOG Δ-13 (Stage 3 Q2.5 Option A) |
| Severity | medium |
| Test? | Playwright (`phase_h_filtering.spec.ts` scenarios 1 + 7) |
| Statement | When `selectedMode === null`, within each section the visual order is sorted by tuple `(statusPriority, extractNumber(code))` where status priority is `available=0 < reserved=1 < occupied=2`. Section assignment itself is by id-range (unchanged from Phase E). |
| Why it matters | Flutter parity (doc 06 §5.3). A card flipping status will visually shift WITHIN its section: e.g. R#005 reserved jumps to the reserved cluster of Section 0. Picked over "stable positions" via owner decision (Stage 3 Q2.5 Option A). |

### C-25 — Filter-control visibility gates on `breakfast_started` at the component level

| Field | Value |
|---|---|
| Category | architectural / visual |
| Phase added | H+ (CR-0014c) |
| Source | CHANGELOG Δ-13c |
| Severity | medium |
| Test? | manual (verify pre-breakfast: no tabs / no chips / search visible at all 3 breakpoints) |
| Statement | Filter controls — `<ModeTabs />` and `<CategoryFilterChips />` — MUST self-gate on `appState.breakfast_started` via an early `if (!breakfastStarted) return null` at the top of the component body. `<SearchField />` is the exception: it stays mounted pre-breakfast (operational rationale: pre-service category tagging needs lookup-by-code) but switches to a row-filling width variant. Wrappers in `AppBar.jsx` MAY also gate redundantly, but the canonical, authoritative gate lives inside each component. Also: `selectedMode` MUST be cleared to `null` in both `useResetApp.onSuccess` and `useStartBreakfast.onSuccess` so a previously-active tab does not re-appear when tabs remount on the next breakfast cycle. (This adds a lifecycle-clear obligation on top of C-22's "client-only" rule.) |
| Why it matters | Tabs filter on `Reserved`/`Occupied` states — both impossible pre-breakfast — so showing them violates the principle of progressive disclosure and makes the AppBar look visually broken when paired with an inert 144 px search input. Self-gating at the component level keeps the rule co-located with the rendering code; any future mount site of these components automatically inherits the gate. |

### C-26 — Report timezone semantics: Asia/Kolkata midnight boundaries

| Field | Value |
|---|---|
| Category | contract / behavioural |
| Phase added | I (CR-0015) |
| Source | CHANGELOG Δ-14 (Stage 3 Q2 Option B) |
| Severity | high |
| Test? | Phase J pytest scenarios + manual smoke (verify a 9 PM IST session on 30 May appears in the 30 May report, not 31 May) |
| Statement | All four report endpoints (`/api/reports/current-date`, `/api/reports/day-wise`, plus their `/export` siblings) interpret the `from` and `to` query parameters (ISO date strings `YYYY-MM-DD`) as **Asia/Kolkata calendar dates**. A single helper `core/tz.py::ist_day_bounds(d)` converts each picked date to a UTC `[start, end]` window: `start = combine(d, 00:00:00, tz=IST) → UTC`; `end = combine(d, 23:59:59.999999, tz=IST) → UTC`. All Mongo `$gte`/`$lte` filters use these UTC instants. Day Wise grouping by date ALSO uses IST-local date extraction (not UTC). |
| Why it matters | `waiting_sessions.timestamp` is stored UTC (per C-19). A 9 PM IST event on 30 May lands at 15:30 UTC on 30 May, so naive UTC midnight-bucketing gives the right answer here — but a 1 AM IST event on 31 May lands at 19:30 UTC on **30 May**, and would be wrongly bucketed under 30 May if we used UTC boundaries. IST boundaries match the hostess's wall-clock mental model and what they expect to see in the report. |

### C-27 — Report page visual style lock

| Field | Value |
|---|---|
| Category | visual contract |
| Phase added | I (CR-0015) |
| Source | CHANGELOG Δ-14 (Stage 3 Q4 + Q5 + Stage 2 §5) |
| Severity | medium |
| Test? | Visual smoke at desktop + mobile (verify colours and contrast). |
| Statement | The Report page (`/reports`) MUST render with the following locked palette: (1) Tab bar background `#22C55E` (green-500). (2) Active tab pill: **white background + `#F97316` (orange-500) text**, `rounded-md`, bold (passes WCAG AA at small sizes — rejected pure-orange-on-green per Stage 3 Q4). (3) Inactive tab text: white on green, regular weight, no pill. (4) Summary card palette (Current Date tab): Rooms = `bg-#DBEAFE / text-#2563EB`, Sessions = `bg-#FED7AA / text-#EA580C`, Avg = `bg-#DCFCE7 / text-#16A34A`, Max = `bg-#FECACA / text-#DC2626`, Min = `bg-#E9D5FF / text-#7C3AED`. (5) Day Wise table value cells: Avg = `#16A34A` bold, Max = `#DC2626` bold, Min = `#7C3AED` bold (same hues as Summary cards for cross-tab semantic consistency). (6) Room badge: `bg-#F97316 / text-white`, `rounded-md`. (7) Quick-filter chip text: `#2563EB` (blue-600). Future tweaks require a new CR. |
| Why it matters | Locks visual identity against accidental drift. The orange-pill-on-green tab bar is the hostess's most recognisable visual signal that they're on the Reports screen; changing it during incremental polish would be a brand regression. The Summary↔Day-Wise colour pairing also encodes meaning (Avg=green=good, Max=red=long, Min=purple=short) — keeping this synchronised across both tabs preserves at-a-glance scannability. |

---

## Superseded / historical

> _None yet._

---

## How to add a constraint

1. Discover or refine an invariant during Stage 2 / 3 of a CR.
2. Append a `C-NN` entry here with a unique number.
3. Reference the constraint in the relevant CHANGELOG Δ entry.
4. If you can write a test for it, do — and update the `Test?` field.
5. Never edit existing constraints in-place; supersede with a new `C-NN`
   and mark the old one `SUPERSEDED → C-MM`.
