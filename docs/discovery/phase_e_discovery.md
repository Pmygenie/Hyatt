# Phase E — Discovery & Analysis (RETROFIT)

> **Retrospective.** Phase E predates the formal Stage 2.
>
> Source CR: **CR-0006** in `/app/memory/CR_LEDGER.md`.
> Status: **HISTORICAL — closed retrospectively.**

---

## 1. Phase E scope

**Goal**: Read-only React grid that mirrors Flutter's home screen with
full visual parity. No mutations, no dialogs, no timers.

Deliverables:
- Zustand store + TanStack Query wiring
- AppShell + AppBar + TableGrid + SectionGrid + DottedDivider
- 3 card variants (Available, Reserved, Occupied)
- Category coloring with priority + dots
- Responsive 2 → 14 column grid

---

## 2. Facts log

| # | Fact |
|---|---|
| F-E-01 | Read-only contract — no mutations from frontend in this phase |
| F-E-02 | Zustand store keyed by `code`; cards subscribe to their slice |
| F-E-03 | Category coloring uses priority (VIP > Email > Complain) |
| F-E-04 | Card chrome (badge, "+", text, bars) uses fixed greys |
| F-E-05 | Responsive breakpoints 2 → 14 cols based on viewport + orientation |

---

## 3. Unknowns log (gaps identified retrospectively)

| # | Question that should have been asked | Closed by |
|---|---|---|
| U-E-01 | What are the exact card chrome colours, in hex? | Δ-04 (created **during** Phase E, not before) |
| U-E-02 | Should responsive breakpoint values be configurable or hardcoded? | Hardcoded today; no rationale captured |
| U-E-03 | Should design tokens live in CSS variables or per-component inline styles? | Inline styles chosen by default; **C-10** auto-test gap (U-04 in UNKNOWNS.md) |
| U-E-04 | Does the AppBar need any Phase E-only controls? | No — but the slot was reused at Phase F for lifecycle buttons |

---

## 4. Constraints discovered (now in CONSTRAINTS.md)

- **C-10** — Card chrome colours never change with category

This is the post-hoc constraint that forced Δ-04 to be written during
Phase E. With the new flow, it would have been a Phase A or pre-Phase E
discovery output.

---

## 5. Risks discovered

- **Visual regression risk** — chrome colour invariants live as inline
  styles across 5+ files. No automated test (U-04 in UNKNOWNS.md). A
  refactor could silently break parity.

---

## 6. Code archaeology

| What we did | What we missed |
|---|---|
| Built 3 card variants | Built them before Δ-04 was locked — required visual touch-up |
| Wired Zustand selectors | OK |
| Hard-coded breakpoint values | No design-token consolidation |

---

## 7. Discovery checklist (retrospective)

- [x] AppShell + AppBar layout
- [x] 3 card variants
- [x] Category coloring + dots
- [x] Responsive grid
- [ ] **MISSED**: Card design spec **before** implementation (Δ-04 came mid-phase)
- [ ] **MISSED**: Design tokens consolidation
- [ ] **MISSED**: Visual regression test for chrome lock

---

## 8. Lessons applied

- Phase F's `docs/23_phase_f_dialog_spec.md` was created **before**
  implementation, learning from Phase E's gap.
- Discovery doc template (Phase G+) explicitly asks "Are visual specs
  locked before implementation?" in §7.

---

## 9. Stage 3 entry criteria (retrospective)

Closed when the grid loaded all 177 tables with correct sectioning and
category coloring. Δ-04 was retrofitted into the CHANGELOG mid-phase
when the customer reviewed the cards.
