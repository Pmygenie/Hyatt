# Phase F — Discovery & Analysis (RETROFIT)

> **Retrospective.** Phase F was the FIRST phase to use formal Q&A
> intake (the 5 design questions answered 2026-05-29). It was also the
> phase where the user observed that "Planning was actually doing
> Discovery + Analysis" — directly driving CR-0008 (Stage 2 formalisation).
>
> Source CR: **CR-0007** in `/app/memory/CR_LEDGER.md`.
> Status: **HISTORICAL — closed retrospectively, but with the most
> complete trail of any pre-CR-0009 phase.**

---

## 1. Phase F scope

**Goal**: Interactive layer on top of Phase E. 3 status-aware dialogs,
dynamic table creation, category multi-select, lifecycle controls,
optimistic mutations.

Deliverables:
- 6 components in `frontend/src/components/dialog/`
- 1 component in `frontend/src/components/category/`
- 2 components in `frontend/src/components/controls/`
- Mutations API + hooks layer
- Selection store
- Card click router

---

## 2. Facts log

| # | Fact | How discovered |
|---|---|---|
| F-F-01 | `location_type: "indoor" \| "outdoor"` already exists in `models/payloads.py` | code-archaeology grep |
| F-F-02 | No `room_number` field exists in any model | code-archaeology grep (decided: relabel `code`) |
| F-F-03 | All 14 backend endpoints from Phase D / D' are sufficient — zero backend changes needed | API surface review |
| F-F-04 | `version` field already increments at backend; needed only frontend If-Match wiring | code-archaeology |
| F-F-05 | `app_state.selected_tables` exists but is not consumed by any frontend code | logged as U-01 |
| F-F-06 | `_TableDialogState` in Flutter implements pre-fill on Reserved/Occupied | Flutter source read |

---

## 3. Unknowns log (asked at intake, all closed in Stage 3)

| # | Question | Answer | Stage 3 artefact |
|---|---|---|---|
| U-F-01 | Close form comment: textarea or single-line? | single-line | Δ-05 decision #1 |
| U-F-02 | Reserved/Occupied dialog initial state: blank or pre-fill? | pre-fill | Δ-05 decision #2 |
| U-F-03 | Reserve-from-Occupied: same-party edit or new reservation? | same-party edit | Δ-05 decision #3 |
| U-F-04 | Does `location_type` exist in the model? | yes | Δ-05 decision #4 |
| U-F-05 | "Room Number" header — new field or table code relabel? | table code | Δ-05 decision #5 |

All 5 were closed before any code was written. **First phase to
formally close all unknowns at Stage 3.**

---

## 4. Constraints discovered (now in CONSTRAINTS.md)

- **C-02** — Frontend mutations send `If-Match: <version>` header
- **C-11** — Selection blue border `#2196F3` overrides category border
- **C-14** — Selection store is client-only (cleared on Start Breakfast / Reset)

---

## 5. Risks discovered

- **R-G-02 (forward-looking)** — Polling churn during long-running
  dialog interactions. Not a Phase F problem (no polling yet) but
  flagged for Phase G.
- **U-02** — "Add Extra Table" visibility has dead branches awaiting
  Phase H filter state.

---

## 6. Code archaeology

| What we did | Quality |
|---|---|
| Grep'd `models/payloads.py` for `location_type` | ✅ Caught |
| Grep'd backend for `room_number` | ✅ Caught (absence) |
| Read `_TableDialogState` in Flutter | ✅ Implicit (via PRD §4) |
| Read existing card components for click handler patterns | ✅ Done |
| Verified Sonner toast was already installed | ✅ Done |

---

## 7. Discovery checklist (retrospective)

- [x] All 5 Q&A unknowns closed before code
- [x] Backend payload surface verified to be sufficient
- [x] Existing card / hook / store patterns reused
- [x] `docs/23_phase_f_dialog_spec.md` written **before** implementation
- [x] Optimistic CC pattern (Δ-06) explicitly locked
- [x] Pre-breakfast tap semantics (Δ-07) explicitly locked

---

## 8. Lessons applied

- **First phase to lock visual + UX spec before implementation** — see
  `docs/23_phase_f_dialog_spec.md`. Phase G plan doc continues this
  pattern.
- **Customer's observation post-implementation** drove CR-0008 (Stage 2
  formalisation): of the 5 questions asked, Q4 + Q5 could have been
  closed by 30 sec of grep — a "discovery laziness" pattern that the
  new flow eliminates.

---

## 9. Stage 3 entry criteria (retrospective)

All 5 unknowns answered → Δ-05, Δ-06, Δ-07 written → implementation
began. The cleanest gating of any phase to date. Closure took place
2026-05-29 with end-to-end Playwright smoke (7/7 scenarios).
