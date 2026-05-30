# Unknowns Log

> **Append-only register of open questions.** Every CR and every phase
> contributes unknowns here at intake; each item is closed by a CHANGELOG
> Δ-NN reference, an IF-NN reference, or a discovery-doc citation.
>
> Owner: any agent during Stage 2 (Discovery & Analysis).
> Closure rule: never delete; mark `RESOLVED` and link the artefact that
> closed it.

---

## Format

```
### U-NN — <one-line question>

| Field | Value |
|---|---|
| Raised | YYYY-MM-DD |
| Phase | A / B / C / D / D' / E / F / G / H / ... |
| Origin | customer-ask / phase-kickoff / qa-finding / code-archaeology |
| Status | OPEN / IN-DISCOVERY / RESOLVED / WONTFIX / DEFERRED |
| Resolved | YYYY-MM-DD (only if Status != OPEN) |
| Closed by | CHANGELOG Δ-NN  /  IF-NN  /  docs/<path>  /  inline note |
```

---

## Active register

### U-01 — Backend `app_state.selected_tables` field is unused; should it be wired up or removed?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | F |
| Origin | code-archaeology (during Phase F session) |
| Status | OPEN |
| Notes | Phase F introduced a client-only `useSelectionStore` (Zustand) for pre-breakfast tap selection. The pre-existing backend field `app_state.selected_tables` is not read or written by any frontend code. Either we wire it up for multi-device session continuity or we remove it from the model. Leaving it as dead code creates contract drift risk. |

### U-02 — "Add Extra Table" button visibility depends on Phase H filter state; current implementation has dead branches

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | F |
| Origin | phase-kickoff (Phase F dialog spec) |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-13 (CR-0014) |
| Notes | **Decision**: `+ Add Extra Table` is visible iff `breakfast_started === true && selectedMode === null`. Hidden whenever a status mode tab is active (Not Arrived / Waiting / Seated). Doc 06 §6. Implemented in `TableGrid.jsx` Slice 5 of Phase H. |

### U-03 — Two-tab / two-device behaviour during Phase G polling is undefined for stale optimistic state

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G (raised pre-emptively) |
| Origin | phase-kickoff (Phase G discovery) |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 |
| Notes | **Decision**: Pause polling while any mutation is in flight. Server stays the source of truth — on poll resume, query is invalidated and refetched. 409 conflict UX (toast + invalidate) is unchanged. No queue, no merge — drop in favour of server state on next poll. |

### U-04 — Card chrome colour invariants (Warning #10) have no automated test

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | E (latent) |
| Origin | code-archaeology |
| Status | OPEN |
| Notes | Δ-04 locks card chrome colours (badge, "+", text, "Waiting" bar, "Clear" bar) as fixed regardless of category. Today these are inline `style={{...}}` assignments scattered across 5 files; a future refactor could break parity silently. Need either (a) a Playwright visual regression test or (b) a `tokens.css` consolidation. |

### U-05 — No `.env.example` checked in; agents reconstructing env after rollback have to guess

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | B (latent) |
| Origin | qa-finding (today's session re-cloned the repo and had to recreate env files manually) |
| Status | OPEN |
| Notes | Solution: commit `backend/.env.example` and `frontend/.env.example` with placeholder values + comments. Keeps `.env` itself in `.gitignore`. |

### U-06 — Pydantic ↔ JS contract drift has no detection

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | B (latent) |
| Origin | code-archaeology |
| Status | OPEN |
| Notes | Frontend payload shapes are hand-typed against `models/payloads.py`. A backend rename or field deletion would surface only at runtime via 422 errors. Solutions: (a) emit OpenAPI from FastAPI + frontend type generation, (b) shared JSON Schema in `docs/`, (c) consumer-driven contract tests. Pick one before Phase H so admin CRUD payloads stay safe. |

### U-07 — No formal data-quality assertion for the seed (177 tables / section ranges / sort_order)

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | C (latent) |
| Origin | code-archaeology |
| Status | OPEN |
| Notes | A regression in `scripts/seed_v1.py` could silently change section bucketing. Add a unit test: "after seed, section 0 has X cards, section 4 has Y cards, no duplicate codes, no nulls in `sort_order`". |

### U-08 — Toast surface for success confirmations is unimplemented

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | F (latent) |
| Origin | phase-kickoff |
| Status | DEFERRED |
| Notes | Phase F wires `sonner` for errors and 409 only. Reset and Add Extra Table currently silently succeed. UX call: do we want positive confirmations? If yes, add at Phase H. |

---

### U-G-01 — Should the 10s polling interval be configurable via env var?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 (locked decision #1) |
| Notes | **Decision**: 10s interval, configurable via `REACT_APP_POLL_INTERVAL_MS` (default `10000`). Allows easy tuning without code change if tablet fleet grows. |

### U-G-02 — Should polling pause on hidden tab?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 (locked decision #2) |
| Notes | **Decision**: Yes — pause when `document.visibilityState === 'hidden'`, resume on focus. Mitigates bandwidth waste + R-G-01 (browser tab throttling re-tick on focus). |

### U-G-03 — Where should the 1s tick live?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 (locked decision #3) |
| Notes | **Decision**: Tick lives in Zustand store (`useAppStore.tick` + `bumpTick()`). Selector subscription ensures only timer-bearing cards re-render. Matches doc 16 §3.2 reference design. |

### U-G-04 — Expose a "last refreshed" badge?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 (locked decision #4) |
| Notes | **Decision**: No — silent refresh. AppBar stays clean; cards updating live is the visible cue. May revisit in a later phase if hostesses ask for it. |

### U-G-05 — Reconcile-on-mount strategy?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 (locked decision #5) |
| Notes | **Decision**: TanStack Query `staleTime: 0` on `useTables` query (existing `staleTime: 5000` is dropped). Forces immediate refetch on mount, no need for explicit `invalidateQueries`. |

### U-G-06 — Poll vs in-flight mutation merge strategy?

| Field | Value |
|---|---|
| Raised | 2026-05-29 |
| Phase | G |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-11 (locked decision #6) — overlaps with U-03 closure |
| Notes | **Decision**: Pause polling while ANY mutation is pending. Implemented via `useIsAnyMutationPending()` selector wired into `useTables` `refetchInterval: (q) => isPending ? false : 10000`. Polling resumes immediately on mutation settle (success or error). |

### U-G-07 — Where to enforce UTC offset on datetime serialisation?

| Field | Value |
|---|---|
| Raised | 2026-05-30 (CR-0013 hotfix discovery) |
| Phase | G+ |
| Origin | bug-investigation |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-12 (CR-0013) |
| Notes | **Decision**: Enforce **at the model boundary** via a Pydantic `field_validator` on `TableDoc` (and peers) that coerces naïve datetimes read from Mongo to `tzinfo=UTC`. This keeps the fix at the API serialisation layer (single source of truth) rather than scattering `Z`-append logic across every service. Client adds a **defensive** `Z`-append guard in `time.js` as belt-and-braces — not the primary fix. |

---

## Resolved register (closed items)

> Resolved items below. Items move here once resolved, with their closing artefact.

_Note: U-03 and U-G-01..06 are resolved 2026-05-30 by Δ-11. They remain in the
Active register above (each row's `Status: RESOLVED`) per the append-only rule._

### Template entry (commented)

```
### U-00 — example resolved item
| Raised      | 2026-05-29     |
| Phase       | F              |
| Origin      | phase-kickoff  |
| Status      | RESOLVED       |
| Resolved    | 2026-05-29     |
| Closed by   | CHANGELOG Δ-05 |
| Note        | Original question: "Should the close-form comment be a textarea?" Answered single-line input per customer 2026-05-29. |
```

---

## CR-0014c additions (Phase H pre-breakfast filter row simplification)

### U-H-05 — Should `<ModeTabs />` be hidden pre-breakfast?

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | H+ (CR-0014c) |
| Origin | customer-ask (screenshot review) |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-13c |
| Note | YES — hide via component-level self-gate matching `CategoryFilterChips.jsx` precedent (line 25). Tabs filter on `Reserved`/`Occupied` states, neither of which can exist before `breakfast_started === true`. |

### U-H-06 — Should `<SearchField />` ALSO be hidden pre-breakfast?

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | H+ (CR-0014c) |
| Origin | customer-ask |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-13c |
| Note | NO. Customer rationale: "in case of category hostess can search, it make easy for hostess" — pre-breakfast the hostess uses search to locate cards while applying VIP / Email / Complain category tags through `CategoryMultiSelectPanel`. |

### U-H-07 — How should `<SearchField />` render pre-breakfast given it sits alone?

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | H+ (CR-0014c) |
| Origin | phase-kickoff (CR-0014c Stage 2) |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-13c (locked decisions #2) |
| Note | Auto-grow to fill its row. Desktop: `w-full max-w-md` (~448px), centred in flex-1. Tablet: `flex-1` so input fills the whole row 2. Mobile: render always-expanded variant (skip the icon-collapse interaction entirely while pre-breakfast). |

### U-H-08 — What happens to `selectedMode` on Reset / Start Breakfast?

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | H+ (CR-0014c) |
| Origin | code-archaeology (Stage 2 risk R-Hc-01) |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-13c (locked decisions #4); amends C-22 |
| Note | Clear `selectedMode` to `null` in BOTH `useResetApp.onSuccess` and `useStartBreakfast.onSuccess`. Prevents a previously-active tab from persisting through a lifecycle transition and silently re-appearing when tabs remount in the next breakfast cycle. |

---

## CR-0015 additions (Phase I — Reports & Export)

### U-I-01 — "Week" quick-filter chip semantics

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | I (CR-0015) |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-14 |
| Note | Last 7 days inclusive of today (`from = today − 6 days`, `to = today`). Rejected: Mon-Sun calendar week. |

### U-I-02 — Date filtering timezone interpretation

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | I (CR-0015) |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-14; locked as C-26 |
| Note | Asia/Kolkata (IST) midnight boundaries. Picker dates → IST calendar days → UTC `[start, end]` via `core/tz.py::ist_day_bounds(d)`. Rejected: server UTC midnight, browser TZ. |

### U-I-03 — PDF library choice

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | I (CR-0015) |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-14 (Stage 3 default applied) |
| Note | `reportlab`. Customer skipped → recommended default applied. Pure Python, no system libs. |

### U-I-04 — Tab bar contrast fix

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | I (CR-0015) |
| Origin | phase-kickoff (WCAG audit) |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-14; locked in C-27 |
| Note | White pill background + orange `#F97316` text for active tab. Passes WCAG AA at small font sizes. |

### U-I-05 — Default expand state for Room cards (Current Date tab)

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | I (CR-0015) |
| Origin | phase-kickoff |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-14 |
| Note | First room expanded, all others collapsed. Tap on any card header toggles its own state. |

### U-I-06 — Day Wise table column set

| Field | Value |
|---|---|
| Raised | 2026-05-30 |
| Phase | I (CR-0015) |
| Origin | screenshot-archaeology |
| Status | RESOLVED |
| Resolved | 2026-05-30 |
| Closed by | CHANGELOG Δ-14 (customer "a.2.yes") |
| Note | 6 columns: `Date | Rooms | Sessions | Avg Time | Max Time | Min Time`. Date is leftmost and sticky on mobile. |

---

## Onboarding rule for new agents

When you start a new phase or CR:

1. Read this file before writing any code.
2. Promote any DEFERRED items whose phase has now arrived to OPEN.
3. As Stage 2 (Discovery & Analysis) finds new unknowns, append them.
4. As Stage 3 (Decision & Spec Freeze) closes them, move to Resolved with the Δ/IF/doc reference.

This file is the **only** place where unanswered questions live. Do not
scatter open questions across PRD/AGENT_HANDOFF/code comments.
