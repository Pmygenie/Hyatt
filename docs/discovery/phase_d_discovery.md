# Phase D — Discovery & Analysis (RETROFIT)

> **Retrospective.** Phase D predates the formal Stage 2.
>
> Source CR: **CR-0004** in `/app/memory/CR_LEDGER.md`.
> Status: **HISTORICAL — closed retrospectively.**

---

## 1. Phase D scope

**Goal**: Implement the core table state machine via 14 backend
endpoints. Wire provider/service/router layers per the dual-mode design
(Δ-01).

Deliverables (in `backend/`):
- `providers/local_provider.py` — Mode A
- `services/tables_service.py` — state machine logic, version-bumping
- `routers/tables.py`, `routers/categories.py`, `routers/app_state.py`
- 14 endpoints (state machine + dynamic + categories + lifecycle)

---

## 2. Facts log

| # | Fact |
|---|---|
| F-D-01 | 7 state-machine transitions match `docs/03 §3` exactly |
| F-D-02 | `version` filter in `find_one_and_update` provides 409 semantics |
| F-D-03 | `If-Match` header is **NOT** validated at backend (only the body's `version` field is checked) |
| F-D-04 | `app_state.start_breakfast` toggles `breakfast_started: true` (irreversible until reset) |
| F-D-05 | `Reset` clears `tables.status`, `categories`, `dynamic` tables, and `app_state` flags — but NOT `waiting_sessions` |

---

## 3. Unknowns log (gaps identified retrospectively)

| # | Question that should have been asked | Closed by |
|---|---|---|
| U-D-01 | Where does optimistic-CC version live in the request — body or header? | Today: backend reads body field. Frontend now also sends `If-Match` header (Δ-06). **Inconsistency**: header is sent but ignored. **STILL OPEN** as a contract clarification needed at Phase G or H. |
| U-D-02 | What HTTP status code do we use for state-machine violations? | 409 Conflict — but no doc captures whether 409 means "version stale" or "transition invalid" or both. Both, today. |
| U-D-03 | Should categories go through the provider layer or bypass it? | Decided post-hoc: bypass (C-12). Should have been locked at Phase D. |
| U-D-04 | What error envelope do all endpoints share? | FastAPI default `{detail: "..."}`. Not formally specified. |
| U-D-05 | Are there idempotency requirements on mutations? | Not specified. Today, every mutation is non-idempotent. |

---

## 4. Constraints discovered (now in CONSTRAINTS.md)

- **C-01** — `TableService` never imports Motor
- **C-03** — Service layer monopoly on state-machine fields
- **C-12** — Categories bypass the provider

---

## 5. Risks discovered

- **Backend If-Match handling gap** — backend reads body, frontend sends
  header. Currently works because both are populated, but a future
  agent could send only the header and silently lose CC enforcement.

---

## 6. Code archaeology

| What we did | What we missed |
|---|---|
| Implemented all 7 transitions | Did not document failure-mode catalogue per endpoint |
| Wired version-bumping | Did not centralise the bump logic — each mutator increments by hand |
| Routed categories separately | Did not formalise the bypass rule (C-12 came later) |

---

## 7. Discovery checklist (retrospective)

- [x] All 7 transitions mapped to endpoints
- [x] Version field on every mutation
- [x] Service-layer monopoly enforced
- [ ] **MISSED**: Per-endpoint failure-mode catalogue
- [ ] **MISSED**: Idempotency strategy
- [ ] **MISSED**: Header vs body for version (still inconsistent)

---

## 8. Lessons applied

- The 409 UX (toast + invalidate) was decided **post-implementation** at
  Phase F (Δ-06). Should have been part of Phase D's discovery.
- The categories-bypass rule is now constraint C-12 but lived as
  tribal knowledge for ~3 months.

---

## 9. Stage 3 entry criteria (retrospective)

Closed when all 18 tests passed against the 14-endpoint surface. No
formal owner sign-off captured.
