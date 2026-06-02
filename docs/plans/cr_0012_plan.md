# CR-0012 — Card-layout & typography polish (Stage 4 plan, retrofitted at closure)

> **Status: CLOSED 2026-05-29.** Plan doc retrofitted at closure for audit.
>
> Source CR: **CR-0012** in `/app/memory/CR_LEDGER.md`.

---

## 1. Source artefacts

| Artefact | Status |
|---|---|
| Customer screenshots (5 images, 4 explicit + 2 latent issues) | LOCKED |
| Q-A through Q-D answered | LOCKED |
| CHANGELOG Δ-10 | LOCKED |
| CR ledger row CR-0012 | CLOSED |

---

## 2. Locked decisions

| Decision | Source |
|---|---|
| Drop aspect-ratio + max-height; use `grid-auto-rows: minmax(135px, auto)` | Q-C 135px |
| Unified 11px typography scale (incl. code badge) | Q-A 11px |
| Time string always shown; action bar fixed height with `shrink-0` | Q-B |
| Multi-viewport sweep at 768 / 1280 / 1920 | Q-D |
| `<DottedDivider>` margin `my-4` → `my-2` | Issue #4 |
| NR label gap `pt-3` → `pt-0.5` | Issue #4 |

---

## 3. Slice list (delivered)

| # | Slice | Files | Status |
|---|---|---|---|
| 1 | Grid sizing rule swap | `SectionGrid.jsx` | ✅ DONE |
| 2 | Typography unification (11px scale) | `AvailableCard.jsx`, `ReservedCard.jsx`, `OccupiedCard.jsx` | ✅ DONE |
| 3 | NR label tightening + divider margin | `TableGrid.jsx`, `DottedDivider.jsx` | ✅ DONE |
| 4 | Action bar `shrink-0` + always-visible time slot | `ReservedCard.jsx`, `OccupiedCard.jsx` | ✅ DONE (folded into Slice 2) |
| 5 | Multi-viewport Playwright sweep | tests | ✅ DONE (3 viewports verified) |

---

## 4. Test results (Stage 6)

| Bar | Result |
|---|---|
| Lint | ✅ Clean across `frontend/src` |
| Backend pytest | ✅ N/A — zero backend changes (waived per plan rules) |
| Frontend unit | ✅ N/A — visual/UX-only, Playwright covers (waived) |
| Playwright sweep | ✅ Verified at **1920** (top + NR), **1280** (laptop), **768** (tablet portrait). No content overflow, uniform card heights, unified typography, tight NR label |

---

## 5. Stage 7 audit

CR_LEDGER → CLOSED · CHANGELOG Δ-10 · plan doc archived · AGENT_HANDOFF
updated. Phase G (CR-0010) remains unblocked; Stage 3 owner gate still
pending whenever the customer is ready.
