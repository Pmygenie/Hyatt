# Change Request Ledger

> **Append-only register of every change.** Every change — feature, bug,
> deviation, or architectural shift — gets one row here from intake to
> closure. Each row records the **owner**, **approval**, and **comments**.
>
> Per governance rule Q5 (set 2026-05-29): all 7 stages apply to every
> change. There is no "lite" flow. The size of the change shows up in
> the artefacts produced (a one-line fix produces minimal docs; a phase
> produces full docs), but the **process** is identical.
>
> Owner: the human or named agent accountable for the change end-to-end.
> Approval: the stage-3 sign-off that unblocks implementation.

---

## Format

```
### CR-NNNN — <one-line title>

| Field | Value |
|---|---|
| Type | phase / feature / bug / deviation / arch / docs |
| Owner | <name / role> |
| Raised | YYYY-MM-DD |
| Approved | YYYY-MM-DD by <name>  (Stage 3 gate) |
| Closed | YYYY-MM-DD |
| Status | INTAKE / DISCOVERY / DECISION / PLANNING / IMPLEMENTATION / QA / CLOSED / WITHDRAWN |
| Discovery doc | /app/docs/discovery/<file>.md  (or "n/a — bug fix") |
| Plan doc | /app/docs/plans/<file>.md  (or "n/a") |
| CHANGELOG entries | Δ-NN, IF-NN, ... |
| CONSTRAINTS introduced | C-NN, ... |
| Owner comments | (free text — observations, surprises, follow-ups) |
| Approval comments | (free text from owner at Stage 3 gate) |
```

---

## Active register

### CR-0001 — Phase A: Project Understanding & Documentation

| Field | Value |
|---|---|
| Type | phase |
| Owner | (retrofit — original owner not recorded) |
| Raised | 2026-01 |
| Approved | 2026-01 by customer |
| Closed | 2026-01 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_a_discovery.md` (retrofit) |
| Plan doc | n/a (predates Stage 4 artefact convention) |
| CHANGELOG entries | IF-01, IF-02 (post-hoc) |
| CONSTRAINTS introduced | n/a (predates CONSTRAINTS register) |
| Owner comments | Phase A produced 22 architecture/analysis docs (00-21). Code archaeology of `main.dart` was incomplete — `_TableDialogState` UX details and the dual waiting-time prefix bug were missed (recovered later as Δ-05 and IF-01). |
| Approval comments | (retrofit — not captured) |

### CR-0002 — Phase B: Architecture Setup

| Field | Value |
|---|---|
| Type | phase |
| Owner | (retrofit) |
| Raised | 2026-02 |
| Approved | 2026-02 by customer |
| Closed | 2026-02 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_b_discovery.md` (retrofit) |
| Plan doc | n/a |
| CHANGELOG entries | Δ-03 |
| CONSTRAINTS introduced | n/a (predates CONSTRAINTS register) |
| Owner comments | Skeletons + Tailwind + health endpoints. Δ-03 (doc hierarchy) was an in-flight realisation rather than a pre-locked decision — sign of D&A gap. |
| Approval comments | (retrofit) |

### CR-0003 — Phase C: Database Design & Seed

| Field | Value |
|---|---|
| Type | phase |
| Owner | (retrofit) |
| Raised | 2026-02 |
| Approved | 2026-02 by customer |
| Closed | 2026-02 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_c_discovery.md` (retrofit) |
| Plan doc | n/a |
| CHANGELOG entries | n/a |
| CONSTRAINTS introduced | C-04, C-05, C-06, C-07 (registered today, predate the register) |
| Owner comments | 177 tables seeded; 18 tests pass. Section ranges/sort_order extracted from Flutter without a citation in the seed script — would benefit from inline comments. |
| Approval comments | (retrofit) |

### CR-0004 — Phase D: Core Table Management API

| Field | Value |
|---|---|
| Type | phase |
| Owner | (retrofit) |
| Raised | 2026-05 |
| Approved | 2026-05 by customer |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_d_discovery.md` (retrofit) |
| Plan doc | n/a |
| CHANGELOG entries | Δ-01 (predates Phase D but realised here) |
| CONSTRAINTS introduced | C-01, C-03, C-12 |
| Owner comments | Provider/service/router layers. 14 endpoints. Optimistic CC field added at backend but client UX of 409 wasn't locked until Phase F (Δ-06). |
| Approval comments | (retrofit) |

### CR-0005 — Phase D': Bulk Table Management

| Field | Value |
|---|---|
| Type | phase |
| Owner | (retrofit) |
| Raised | 2026-02 |
| Approved | 2026-02 by customer (refined 2026-05) |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_d_prime_discovery.md` (retrofit) |
| Plan doc | n/a |
| CHANGELOG entries | Δ-02 (with 2026-05 refinement) |
| CONSTRAINTS introduced | C-08, C-09 |
| Owner comments | **Δ-02 refinement is the canonical example of a discovery gap**: original 2026-02 decision included `is_dynamic` and `categories` in admin payloads; only at 2026-05 did the team realise these belong to separate write paths. |
| Approval comments | (retrofit) |

### CR-0006 — Phase E: Frontend Foundation

| Field | Value |
|---|---|
| Type | phase |
| Owner | (retrofit) |
| Raised | 2026-05 |
| Approved | 2026-05 by customer |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_e_discovery.md` (retrofit) |
| Plan doc | n/a |
| CHANGELOG entries | Δ-04 |
| CONSTRAINTS introduced | C-10 |
| Owner comments | Card design spec (Δ-04) was created **during** Phase E rather than before — classic D&A gap. New `phase_e_discovery.md` documents what should have been locked first. |
| Approval comments | (retrofit) |

### CR-0007 — Phase F: Reservation & Seating Workflow UI

| Field | Value |
|---|---|
| Type | phase |
| Owner | E1 agent (this session) + customer |
| Raised | 2026-05-29 |
| Approved | 2026-05-29 by customer (5 design Qs answered before code) |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_f_discovery.md` (retrofit) |
| Plan doc | n/a (predates plans/ convention; slice list lives in `docs/23_phase_f_dialog_spec.md` §8) |
| CHANGELOG entries | Δ-05, Δ-06, Δ-07 |
| CONSTRAINTS introduced | C-02, C-11, C-14 |
| Owner comments | First phase to use formal Q&A intake. 5 questions could have been pre-answered from existing artefacts — drove the introduction of Stage 2 (D&A) as a formal stage. |
| Approval comments | "single-line input · pre-fill · same-party edit · table code as Room Number" — confirmed verbatim by customer 2026-05-29. |

### CR-0008 — Governance refinement: introduce Stage 2 (Discovery & Analysis)

| Field | Value |
|---|---|
| Type | docs / process |
| Owner | E1 agent + customer (this session) |
| Raised | 2026-05-29 |
| Approved | 2026-05-29 by customer |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | n/a (process change) |
| Plan doc | n/a |
| CHANGELOG entries | (this CR added the CHANGELOG header rule for owner/approval/comments) |
| CONSTRAINTS introduced | n/a |
| Owner comments | User observation that "Planning" stage was actually doing Discovery + Analysis work. Refined 6-stage flow into 7 stages, scaffolded UNKNOWNS.md + CONSTRAINTS.md + discovery/. |
| Approval comments | "introduced discovery and analysis layer as suggested" — customer confirmation. |

### CR-0009 — Governance refinement: stage definitions hardening (this CR)

| Field | Value |
|---|---|
| Type | docs / process |
| Owner | E1 agent + customer (this session) |
| Raised | 2026-05-29 |
| Approved | 2026-05-29 by customer (5 blocker Qs answered: 1a/2a/3a/4a/5a) |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | n/a |
| Plan doc | n/a |
| CHANGELOG entries | (governance, no Δ) |
| CONSTRAINTS introduced | n/a |
| Owner comments | Locks: Stage 4 produces `plans/phase_<X>_plan.md`. Stage 3→4 approval is mandatory by owner via `ask_human`. Stage 6 requires lint + pytest + frontend unit + Playwright E2E. Discovery docs retrofitted for A–F. All CRs follow all 7 stages with owner + approval + comments. |
| Approval comments | "1.a / 2.a mandatory by owner / 3.a / 4.a / 5.a with explicit owner and approval comments" — customer 2026-05-29. |

### CR-0010 — Phase G: Timers & State Sync

| Field | Value |
|---|---|
| Type | phase |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-29 (pre-emptive Stage 2 started) |
| Approved | 2026-05-30 by customer ("1. Default: customer (owner) + E1 agent (implementer) / 2. yes / 3. approved") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_g_discovery.md` (LOCKED) |
| Plan doc | `/app/docs/plans/phase_g_plan.md` (LOCKED) |
| CHANGELOG entries | Δ-11 |
| CONSTRAINTS introduced | C-15, C-16, C-17, C-18 |
| Owner comments | First phase running the full new 7-stage flow. Stage 2 outputs ready: 10 facts, 6 unknowns, 4 proposed constraints, 3 risks. Stage 3 gate paused while CR-0011 (Phase F UI/UX polish) was resolved. Approval captured 2026-05-30: defaults accepted, 6 decisions approved. Implementation completed same session. |
| Approval comments | Verbatim: "1.Default: customer (owner) + E1 agent (implementer)  2. yes  3.approved — make sure update the docs and stop after phase G" |

### CR-0011 — Phase F UI/UX polish (8 visual/UX gaps from customer screenshots)

| Field | Value |
|---|---|
| Type | bug / parity-fix |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-29 |
| Approved | 2026-05-29 by customer ("1.a / 2.a / 3.a / 4.a / 5.a" + Q-A through Q-E answered) |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | inline in chat (issue diagnosis section) + Q-A through Q-E lock |
| Plan doc | `/app/docs/plans/cr_0011_plan.md` |
| CHANGELOG entries | Δ-09 |
| CONSTRAINTS introduced | (Δ-09 #6 adds the comment-icon chrome lock — folds into amended C-10) |
| Owner comments | First CR to use the new full 7-stage process end-to-end. 7 implementation slices delivered, 1 pre-existing Phase F bug surfaced and fixed (OccupiedForm not sending comments on Reserve/Reassign). |
| Approval comments | "1. customer (owner) and agent (implementor) / 2. yes / 3. Approved" — customer 2026-05-29. Q-A through Q-E answered same day with explicit visual confirmation via attached image (comment icon position). |

### CR-0012 — Phase F card-layout & typography polish (4 + 2 issues from customer screenshots)

| Field | Value |
|---|---|
| Type | bug / parity-fix |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-29 |
| Approved | 2026-05-29 by customer (Q-A 11px / Q-B always shown / Q-C 135px / Q-D 768-1280-1920) |
| Closed | 2026-05-29 |
| Status | CLOSED |
| Discovery doc | inline in chat (per-issue root cause + Q-A through Q-D lock) |
| Plan doc | `/app/docs/plans/cr_0012_plan.md` |
| CHANGELOG entries | Δ-10 |
| CONSTRAINTS introduced | (CR-0012 amends Δ-09 #3 card sizing; introduces unified 11px typography scale) |
| Owner comments | Fixed 4 explicit issues (overflow, inconsistent gap, oversized people icon, NR label gap) + 2 latent issues spotted in same screenshots (action bar clip, time-string bleed-through). Replaced rigid `aspect-ratio + max-height` model with content-driven `grid-auto-rows: minmax(135px, auto)`. |
| Approval comments | "Q-A 11px / Q-B Always shown / Q-C 135px / Q-D 768-1280-1920. 1. Default owner. 2. yes. 3. already given. 4. Approved" — customer 2026-05-29. |

### CR-0013 — Phase G Hotfix: UTC-aware timestamps

| Field | Value |
|---|---|
| Type | bug / hotfix |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("1. Default: customer (owner) + E1 agent (implementer) / 2. yes / 3. approved") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | inline in chat (root cause + math walk-through with live API capture) |
| Plan doc | inline in chat (file-level scope table) |
| CHANGELOG entries | Δ-12 |
| CONSTRAINTS introduced | C-19 (API datetimes tz-aware ISO-8601), C-20 (no server-pre-formatted display strings) |
| Owner comments | Surfaced immediately after CR-0010 closure. Customer in IST observed `330 Min 17s` on a just-reserved card — exact IST offset. Two stacked bugs: (a) backend pre-formatted `reservation_time` as `"H:MM AM"` using server UTC clock; (b) datetime fields serialised as naïve ISO (no `+00:00`/`Z`), causing JS to parse as local time. Phase G's tick + 10s polling made the latent bug visible — implementation was correct, but the data contract on timestamps silently violated C-15. |
| Approval comments | Verbatim: "1.Default: customer (owner) + E1 agent (implementer)  2.yes  3.approved" |

### CR-0013a — Phase G hotfix cosmetic patch: floor card timers at zero

| Field | Value |
|---|---|
| Type | bug / cosmetic patch (sub-CR of CR-0013) |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("For now, simply prevent negative timer values from being displayed") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | inline in chat (clock-skew diagnosis: container `14:56:58 IST` vs device `14:52:xx IST`, plus full clock-track diagram + report-impact analysis) |
| Plan doc | inline in chat (2-line `Math.max(0, ...)` floor in `time.js`) |
| CHANGELOG entries | Δ-12a |
| CONSTRAINTS introduced | none (cosmetic floor; not a contract change) |
| Owner comments | Surfaced minutes after CR-0013 shipped — once the TZ inflation was removed, residual server↔client clock skew became visible as `-2s` / `-1 Min` on freshly-reserved cards. Confirmed via direct measurement: container wall-clock was a few seconds ahead of the customer's device wall-clock. Server-side `waiting_sessions.seconds` is computed from two same-machine timestamps and is therefore clock-skew immune — Phase I reports will read accurate data regardless of this UI floor. Proper fix (`useServerClockSkew` hook) tracked as a deferred follow-up for Phase H or CR-0014. |
| Approval comments | Verbatim: "yes" (acknowledging the floor-at-zero approach + report-impact summary). |

### CR-0014 — Phase H: Search, Filtering & Categories

| Field | Value |
|---|---|
| Type | phase |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("1. customer (owner) + E1 agent (implementer) / 2.5 option a (Flutter parity, re-sort by status) / 3. approved") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_h_discovery.md` (LOCKED) |
| Plan doc | `/app/docs/plans/phase_h_plan.md` (LOCKED) |
| CHANGELOG entries | Δ-13 |
| CONSTRAINTS introduced | C-21, C-22, C-23, C-24 |
| Owner comments | Phase H delivers 3 client-side filter dimensions (status mode tabs, id-substring search, category chips) + mode-specific layouts (special horizontal scroll for `Waiting` mode). Backend `POST /api/tables/categories/bulk` already existed from Phase F; Phase H is purely frontend. Customer approved Option A (Flutter parity — within-section re-sort by status priority) over Option B (stable positions). Responsive AppBar locked: 1 row desktop, 2 rows tablet, 3 rows mobile, with Reset + Report icon staying top-right on every viewport. |
| Approval comments | Verbatim: "1.customer (owner) + E1 agent (implementer)  2.5 option a (Flutter parity, re-sort by status)  3.approved" |

### CR-0014a — Phase H polish: 6 UI corrections (sub-CR of CR-0014)

| Field | Value |
|---|---|
| Type | bug / polish |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("1. default (customer - owner, agent - implementor) / 2. yes / 3. approve") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | inline in chat (6-issue table with per-issue fix + visual mockups) |
| Plan doc | inline in chat (file-level scope table + clarification round on Waiting layout + mobile chips/search row) |
| CHANGELOG entries | Δ-13a |
| CONSTRAINTS introduced | none |
| Owner comments | Six UI corrections raised right after Δ-13 shipped: pill geometry, drop "All" tab + toggle-off-on-reclick, optimistic chip update, smaller search bar (60% width), mobile layout rebuild (tabs always visible, search/chips share a row, search hides chips on expand, search centred on desktop), Waiting view becomes flat vertical grid (no sections/dividers). All 6 implemented in one pass without governance shortcut — 7-stage flow honoured by walking customer through the spec twice + approval. |
| Approval comments | Verbatim: "1. default (customer - owner , agent - implementor)  2.yes  3.approve" |

### CR-0014b — Phase H polish pass 2: 5 UI corrections (sub-CR of CR-0014)

| Field | Value |
|---|---|
| Type | bug / polish |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("approved") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | inline in chat (4-screenshot reference + 5-issue table) |
| Plan doc | inline in chat (per-viewport visual mockups + file-level scope table) |
| CHANGELOG entries | Δ-13b |
| CONSTRAINTS introduced | none |
| Owner comments | Five corrections raised after reviewing Δ-13a output on iPhone 7 (375px) and iPad (768px) viewports: (1) all pills should share Reset button's `rounded-md` radius — `rounded-full` looked too pill-y next to Reset; (2) on mobile, search icon belongs in TAB row (collapsed) and on expand TABS hide (not chips); (3) mobile chips should be centred; (4) tablet row needs explicit 3-section flex (tabs LEFT · search CENTRE · chips RIGHT); (5) tablet row needs `pt-3` breathing room from brand row. Pure UI polish — no contract changes, no backend, no data migration. |
| Approval comments | Verbatim: "approved" |

### CR-0014c — Pre-breakfast filter row simplification (sub-CR of CR-0014)

| Field | Value |
|---|---|
| Type | bug / polish |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("B) Hide tabs only; promote search to full-width in its row pre-breakfast (auto-grow to fill)") |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/cr_0014c_discovery.md` (LOCKED) |
| Plan doc | `/app/docs/plans/cr_0014c_plan.md` (LOCKED) |
| CHANGELOG entries | Δ-13c |
| CONSTRAINTS introduced | C-25 (filter-control visibility gating on `breakfast_started`) |
| Owner comments | Phase H shipped with `ModeTabs` rendering unconditionally at all breakpoints. Hide-only-tabs would leave a 144px search floating awkwardly; customer picked Option B (hide tabs, search auto-grows to fill its row pre-breakfast — rationale: hostess uses search to find category-tagged tables during pre-service setup). Also clears `selectedMode` on Reset. |
| Approval comments | Verbatim: "B) Hide tabs only; promote search to full-width in its row pre-breakfast (auto-grow to fill) ... A) Open CR-0014c, write the Stage 2 discovery doc, and implement the fix (full 7-stage flow). -- update the docs regarding the change" |

### CR-0015 — Phase I: Reports & Export

| Field | Value |
|---|---|
| Type | phase |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("a.2.yes" — open CR-0015, Day Wise table has Date column as leftmost. Stage 3 design questions answered: Week=last 7 days, TZ=Asia/Kolkata IST, PDF=reportlab default, tab pill=white bg orange text, first room expanded) |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | `/app/docs/discovery/phase_i_discovery.md` (LOCKED) |
| Plan doc | `/app/docs/plans/phase_i_plan.md` (LOCKED) |
| CHANGELOG entries | Δ-14 |
| CONSTRAINTS introduced | C-26 (report timezone — IST midnight boundaries); C-27 (report visual style lock) |
| Owner comments | Phase I delivers the report screen + 3 export formats (XLSX/CSV/PDF). UI follows two locked screenshots: Current Date tab = expandable Room cards with 5-card Summary above (Rooms/Sessions/Avg/Max/Min in 5 different bg colours); Day Wise tab = flat compact table with Date as leftmost (sticky on mobile horizontal scroll), value cells colour-coded green/red/purple to mirror Summary semantics. Quick filters: Today / Week (last 7 days inclusive) / Download (menu opening Excel/CSV/PDF). Date filtering uses Asia/Kolkata midnight boundaries — picker dates are interpreted in IST then converted to UTC for the Mongo `$gte` / `$lte` window. Existing `📊` icon in AppBar wired to new route `/reports`. URL state (tab/from/to) for shareability. |
| Approval comments | Verbatim: "A) Open CR-0015 now, write phase_i_discovery.md... a.2.yes" with Q1/Q2/Q4/Q5 answered as recommended; Q3 (PDF lib) skipped → default reportlab applied. |

### CR-0015a — Phase I UI polish pass 1 (sub-CR of CR-0015)

| Field | Value |
|---|---|
| Type | bug / polish |
| Owner | customer (owner) + E1 agent (implementer) |
| Raised | 2026-05-30 |
| Approved | 2026-05-30 by customer ("A.go" — chose underline tab style + green-lit all 5 fixes) |
| Closed | 2026-05-30 |
| Status | CLOSED |
| Discovery doc | inline in chat (5-issue table + per-element mockups) |
| Plan doc | inline in chat (file-level change table) |
| CHANGELOG entries | Δ-14a |
| CONSTRAINTS introduced | none (refines C-27 visual style — tab pattern + table dividers + default expand) |
| Owner comments | Five UI corrections raised after the CR-0015 closure smoke screenshot: (1) header should be `← Report` not `← Back Reports`; (2) green tab bar + white pill looked bad — replaced with **underline tabs** (Notion/Stripe style); (3) Date range row had dead space on desktop / broke on mobile — merged with QuickFilterRow into ONE card with two modes: md+ inline single row, mobile two stacked rows (From+To on row 1, chips on row 2); (4) Room cards were defaulting to first-expanded — switched to all-collapsed; (5) Day Wise table had no column dividers and was left-aligned — centred all content + added column dividers + row hover state. Pure UI polish — no contract changes, no backend, no schema. |
| Approval comments | Verbatim: "A.go" |

---

## Resolved register (closed CRs)

CRs move here when `Status = CLOSED`. Above table is the active queue;
this section is the historical archive — keep them visible for 3 closed
CRs at a time, then move to `archive/CR_LEDGER_<year>.md` (not yet
needed).

---

## Authoring rules

1. **One row per change**, no exceptions.
2. **Owner is mandatory** at Stage 1 intake. If unknown, write `TBD` and
   resolve before Stage 2 ends.
3. **Approval is mandatory** before Stage 4 (Planning) begins. The agent
   MUST call `ask_human` at the Stage 3 → Stage 4 boundary and capture
   the response in `Approval comments`.
4. **Owner comments** are append-only. Use them to record surprises,
   follow-ups, and the "story" of the change.
5. **Stage transitions** are recorded by editing `Status`. The closure
   timestamp is set when Stage 7 finishes.
6. **Numbering** is monotonic across all CR types (phase, feature, bug,
   docs). Never reuse CR-NNNN numbers.
