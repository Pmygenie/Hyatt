# Phase A — Discovery & Analysis (RETROFIT)

> **Retrospective discovery doc.** Phase A predates the Stage 2 (D&A)
> formal stage. This doc reconstructs what *was* and *should have been*
> investigated, written from the vantage point of 2026-05-29 with the
> benefit of hindsight from Phases B–F.
>
> Source CR: **CR-0001** in `/app/memory/CR_LEDGER.md`.
> Status: **HISTORICAL — closed retrospectively.**

---

## 1. Phase A scope (per `docs/18_phased_migration_roadmap.md`)

**Goal**: Read the Flutter v1.0.0+1 source, document workflows, build the
risk register, and produce the analytical foundation for the migration.

Deliverables produced (all in `docs/`):
- 00 Overview & goals
- 01 Flutter architecture analysis
- 02 Business workflows
- 03 Table state machine
- 04 Data models
- 05 State management & timers
- 06 Search & filtering
- 07 Persistence & storage
- 08 Reporting & export
- 09 Responsive UI
- 10 Validation rules & edge cases
- 11 Migration risk register

---

## 2. Facts log (verified — what was correctly captured)

| # | Fact | Where it ended up |
|---|---|---|
| F-A-01 | Flutter app uses 3 table states (Available, Reserved, Occupied) | docs/03 |
| F-A-02 | 7 transitions exist between the 3 states | docs/03 §3 |
| F-A-03 | All state lives in SharedPreferences with custom keys | docs/07 |
| F-A-04 | Cards visually divide into 5 sections + dynamic NR section | docs/02, docs/22 |
| F-A-05 | Categories: VIP, Email, Complain (priority in this order) | docs/22 §2 |

---

## 3. Unknowns log (gaps identified retrospectively)

These were NOT logged at the time but should have been. Each is now
either CLOSED (by a later Δ entry) or OPEN (still pending).

| # | Question that should have been asked | Closed by |
|---|---|---|
| U-A-01 | Are there two prefixes for waiting-time storage in Flutter? | IF-01 (caught at Phase C, retrofitted) |
| U-A-02 | Does `String.contains` search need regex escaping when ported to Mongo `$regex`? | IF-02 (caught at Phase D) |
| U-A-03 | What is the exact UX of `_TableDialogState`? Single-line or multi-line comment? Pre-fill semantics? | Δ-05 (caught at Phase F kickoff) |
| U-A-04 | What is the exact card visual spec — colour codes, category priority, chrome lock rules? | Δ-04 (caught at Phase E) |
| U-A-05 | Should `is_dynamic` and `categories` belong to admin payloads? | Δ-02 refinement (caught at Phase D' redesign 2026-05) |
| U-A-06 | What is the optimistic concurrency UX on the frontend? | Δ-06 (caught at Phase F) |
| U-A-07 | Does `_TableDialogState` carry "Room Number" as a separate field or is it the table code? | Δ-05 decision #5 (caught at Phase F) |
| U-A-08 | Pre-breakfast tap semantics — selection toggle vs dialog open? | Δ-07 (caught at Phase F) |

---

## 4. Constraints discovered (post-hoc)

| # | Should have been logged at Phase A | Now lives at |
|---|---|---|
| C-04 | Use `code` not `id` for human labels | CONSTRAINTS.md |
| C-06 | `waiting_sessions` survives reset | CONSTRAINTS.md |

---

## 5. Risks discovered (logged at Phase A)

The risk register `docs/11_migration_risks.md` was the one strong
output of Phase A. Risks R-01 through R-12 are well-documented and
were referenced by IF-01 and IF-02.

---

## 6. Code archaeology gaps

| What we did | What we missed |
|---|---|
| Read `main.dart` overall structure | Did NOT exhaustively grep storage key prefixes (missed dual `waiting_time_` / `waitingtime_`) |
| Documented dialog *existence* | Did NOT document each dialog field's pre-fill, validation, button order |
| Documented card sections | Did NOT extract design tokens (hex colours) into a tokens doc |
| Documented categories | Did NOT lock the chrome-vs-tint rule until Phase E (Δ-04) |

---

## 7. Discovery checklist (retrospective)

- [x] Read `main.dart` end-to-end
- [x] Document 3 states + 7 transitions
- [x] Build risk register
- [ ] **MISSED**: Exhaustive grep of all storage keys
- [ ] **MISSED**: Per-dialog UX deep-read with field-level spec
- [ ] **MISSED**: Card design token extraction
- [ ] **MISSED**: Per-endpoint failure-mode catalogue
- [ ] **MISSED**: Frontend state-management strategy (selection store, etc.)

---

## 8. Lessons applied to future phases

This retrospective is the primary source of evidence for **Stage 2
(D&A) becoming a formal stage** in the governance flow. Every gap
above is a discovery activity that, had it happened at Phase A, would
have prevented a later Δ entry or implicit fix.

Specifically:
- **Δ-04** (card design) — would have been a Phase A artefact.
- **Δ-05** (dialog spec) — would have been a Phase A artefact.
- **Δ-07** (pre-breakfast tap) — already in workflows doc, but never explicitly locked.
- **IF-01** (waiting prefixes) — would have been a Phase A grep finding.
- **IF-02** (regex escape) — would have been a Phase A risk-register entry.

---

## 9. Stage 3 entry criteria (retrospective)

Phase A's "Stage 3" was the customer's approval of the 22 docs in early
2026. There was no formal closure of the unknowns above; they leaked
into later phases.

**The corrective action is the new governance flow** — every phase from
Phase G onward will close its discovery items before Stage 3 sign-off.
