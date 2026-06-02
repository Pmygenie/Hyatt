# Phase C — Discovery & Analysis (RETROFIT)

> **Retrospective.** Phase C predates the formal Stage 2.
>
> Source CR: **CR-0003** in `/app/memory/CR_LEDGER.md`.
> Status: **HISTORICAL — closed retrospectively.**

---

## 1. Phase C scope

**Goal**: Pydantic models, Mongo collections + indexes, repositories,
idempotent seed script, baseline test suite (18 tests).

Deliverables:
- `backend/models/` — Tables, AppState, WaitingSession, payloads, enums
- `backend/repositories/` — `tables_repo`, `app_state_repo`, etc.
- `backend/scripts/seed_v1.py` — 177 tables seeded
- 18 pytest tests (passed at Phase C close)

---

## 2. Facts log

| # | Fact |
|---|---|
| F-C-01 | 177 tables across 5 sections + dynamic NR section |
| F-C-02 | Section ranges and skipped numbers extracted from `main.dart` |
| F-C-03 | `code` is the human label, `_id` is internal |
| F-C-04 | `version` field added at create-time, incremented on mutation (optimistic CC) |
| F-C-05 | `waiting_sessions` is its own collection (driven by IF-01 finding) |
| F-C-06 | `location_type` enum: indoor / outdoor (from Flutter parity) |
| F-C-07 | Categories enum: vip / email / complain (from Flutter parity) |

---

## 3. Unknowns log (gaps identified retrospectively)

| # | Question that should have been asked | Closed by |
|---|---|---|
| U-C-01 | Should `app_state.selected_tables` be modelled at all? | NO — turns out it's unused (see **U-01** in UNKNOWNS.md, still OPEN) |
| U-C-02 | Should the seed script include a self-validating data-quality assertion? | **STILL OPEN** — see U-07 in UNKNOWNS.md |
| U-C-03 | Should `categories` be on the `tables` collection or elsewhere? | Decided: on `tables`, with separate write path (Δ-02 refinement) |
| U-C-04 | What are the expected naive-vs-aware datetime gotchas? | Surfaced post-hoc as **C-05** (`ensure_utc()`) |

---

## 4. Constraints discovered (now in CONSTRAINTS.md)

- **C-04** — Use `code` not `id` for human labels
- **C-05** — `datetime` comparisons must use `ensure_utc()`
- **C-06** — `waiting_sessions` is append-only and survives reset
- **C-07** — `version` increments on every mutation

---

## 5. Risks discovered

- IF-01 (dual waiting-time prefixes) was discovered while authoring the
  `waiting_sessions` collection. Properly attributed to Phase A's missed
  grep, but its concrete fix landed in Phase C.

---

## 6. Code archaeology

| What we did | What we missed |
|---|---|
| Extracted section ranges from `main.dart` | **No source citation** in `seed_v1.py` — future agents have to re-derive |
| Modelled all enums | OK |
| Built `to_mongo()` / `from_mongo()` helpers | OK |

---

## 7. Discovery checklist (retrospective)

- [x] Pydantic models for all entities
- [x] MongoDB schema validators
- [x] Idempotent seed
- [x] Baseline test suite
- [ ] **MISSED**: Seed data-quality assertion as a unit test (U-07)
- [ ] **MISSED**: Citation comments in seed script

---

## 8. Lessons applied

- `version` field design enabled Phase F's **C-02** (If-Match header) —
  proper foundation but the *consumption pattern* was decided too late.
- `waiting_sessions` schema correctly anticipated the report layer but
  has no read-path tests yet.

---

## 9. Stage 3 entry criteria (retrospective)

Closed when 18 tests passed and seed produced 177 tables idempotently.
Was not formally checkpointed for unknowns; gaps leaked to later phases.
