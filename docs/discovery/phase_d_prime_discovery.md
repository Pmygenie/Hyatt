# Phase D' — Discovery & Analysis (RETROFIT)

> **Retrospective.** Phase D' is the canonical example of a **discovery
> gap that surfaced as a Δ refinement** three months after the original
> decision (Δ-02 refined 2026-05).
>
> Source CR: **CR-0005** in `/app/memory/CR_LEDGER.md`.
> Status: **HISTORICAL — closed retrospectively.**

---

## 1. Phase D' scope

**Goal**: Manager-only admin tooling — full CRUD for permanent tables
+ CSV/XLSX bulk import.

Deliverables:
- `POST /api/tables` — create permanent table
- `PUT /api/tables/{code}` — update metadata
- `DELETE /api/tables/{code}` (with `?force` flag) — delete
- `POST /api/tables/bulk-import` — CSV/XLSX upload
- Manager-only `/admin/tables` frontend page (UI deferred)

---

## 2. Facts log

| # | Fact |
|---|---|
| F-D'-01 | Original Δ-02 (2026-02) included `is_dynamic` and `categories` in the admin payloads |
| F-D'-02 | Δ-02 was refined 2026-05 to **exclude** both fields |
| F-D'-03 | Force-delete required when status is not `available` |
| F-D'-04 | CSV and XLSX share the same parser (uses `openpyxl` + `pandas`) |

---

## 3. Unknowns log (the canonical example of a D&A gap)

| # | Question that **should have been asked at Phase D' intake** | Closed by |
|---|---|---|
| U-D'-01 | What fields are "floor-plan permanent" vs "session ephemeral"? | Δ-02 refinement (2026-05, 3 months late) |
| U-D'-02 | Who creates dynamic tables — admin or hostess? | Hostess only (`POST /api/tables/dynamic`) — formalised in C-08 |
| U-D'-03 | Who tags categories — admin or hostess? | Hostess only — formalised in C-09 |
| U-D'-04 | What happens to a deleted table's `waiting_sessions` history? | Preserved (referential integrity is loose by design) |
| U-D'-05 | Should bulk import support partial success (some rows fail, some succeed)? | Today: all-or-nothing. Not formally locked. |

The 3-month gap between Δ-02 (2026-02) and its refinement (2026-05) is
the **strongest evidence in the project** that Stage 2 (D&A) needed to
be a formal stage. Had U-D'-01 been asked at intake, the entire
implementation rework would have been avoided.

---

## 4. Constraints discovered (now in CONSTRAINTS.md)

- **C-08** — Dynamic creation route is `/api/tables/dynamic`, not `/api/tables`
- **C-09** — Admin CRUD payloads exclude `is_dynamic` and `categories`

Both were retrofitted **after** the original implementation; both are
now permanent runtime invariants.

---

## 5. Risks discovered

- **Mismatched payload schemas** between bulk-import (CSV) and direct
  POST. Today they share validation, but future schema drift is possible.
- **No audit log** on admin CRUD — Δ-02 explicitly waives this. If
  multi-manager use ever happens, traceability is lost.

---

## 6. Code archaeology

| What we did | What we missed |
|---|---|
| Implemented full CRUD | Originally let `is_dynamic` and `categories` through |
| Added force-delete guard | OK |
| Built CSV/XLSX parser | Did not specify partial-success behaviour |

---

## 7. Discovery checklist (retrospective)

- [x] All 4 admin endpoints
- [x] CSV/XLSX import with `openpyxl`
- [x] Force-delete guard
- [ ] **MISSED**: Per-field "permanent vs ephemeral" classification
  (resolved 3 months late as Δ-02 refinement)
- [ ] **MISSED**: Partial-success behaviour for bulk import

---

## 8. Lessons applied

The Δ-02 refinement is **cited explicitly** in the lessons section of
the new governance flow (`SOURCE_OF_TRUTH.md` § CR governance flow). It
is referenced in:
- `docs/discovery/README.md` — as the cautionary tale
- `CHANGELOG.md` — original Δ-02 entry preserved with its 2026-05
  refinement clause

---

## 9. Stage 3 entry criteria (retrospective)

Closed twice:
- 2026-02 first close (with the field gap)
- 2026-05 second close (with the field gap fixed)

The need for a "second close" is itself the gap-evidence.
