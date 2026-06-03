# CR-0011 — Phase F UI/UX polish (Stage 4 plan, retrofitted at closure)

> **Status: CLOSED 2026-05-29.** Retrofitted plan doc — the implementation
> was done in the same session as Stage 3 approval; this doc captures the
> locked plan for audit.
>
> Source CR: **CR-0011** in `/app/memory/CR_LEDGER.md`.

---

## 1. Source artefacts

| Artefact | Status |
|---|---|
| Customer screenshots (5 images, 8 issues) | LOCKED |
| Q-A through Q-E answered | LOCKED |
| CHANGELOG Δ-09 | LOCKED |
| CR ledger row CR-0011 | CLOSED |

---

## 2. Locked decisions summary

| Decision | Source |
|---|---|
| Card aspect ratio: 4/5 baseline, min-h 130, max-h 180, auto-rows-fr | Q-A |
| Comment icon: right of table-number row | Q-B (with image) |
| NR label: left-aligned with section padding (px-3) | Q-C |
| Optimistic categories: TanStack `onMutate` + atomic rollback | Q-D |
| Panel close: instant hide (no fade) | Q-E |
| Remove "ROOM NUMBER" header label (amends Δ-05 #5) | Issue #3 |
| Inline location row | Issue #4 |
| NR label + divider above Add Extra Table | Issues #6, #7 |
| Comment icon: `MessageSquare` 12px `#6B7280` | Issue #8 |
| Category panel: normal flow (no sticky/overlay) | Issue #1 |
| OccupiedForm Reserve/Reassign now include comments | Pre-existing Phase F bug |

---

## 3. Slice list (delivered)

| # | Slice | Files | Status |
|---|---|---|---|
| 1 | Dialog polish (remove header label, inline location) | TableDialog.jsx, DialogFieldGroup.jsx | ✅ DONE |
| 2 | Card layout lock (aspect-ratio + bounded heights) | SectionGrid.jsx, ReservedCard.jsx, OccupiedCard.jsx | ✅ DONE |
| 3 | NR label + divider above Add Extra | TableGrid.jsx, AddExtraTableButton.jsx | ✅ DONE |
| 4 | Comment icon conditional render | ReservedCard.jsx, OccupiedCard.jsx | ✅ DONE |
| 5 | Category panel → normal flow | CategoryMultiSelectPanel.jsx | ✅ DONE |
| 6 | Optimistic category + auto-clear | useAppStore.js, useTableMutations.js | ✅ DONE |
| 7 | Pre-existing bug fix: comments on Reserve/Reassign | OccupiedForm.jsx | ✅ DONE |

---

## 4. Test plan (Stage 6 outcome)

| Bar | Result |
|---|---|
| **Lint** | ✅ ESLint clean across `frontend/src` |
| **Backend pytest** | n/a — waived per §7 rules: zero backend changes in CR-0011 |
| **Frontend unit** | n/a — waived: visual/UX-only changes, covered by Playwright |
| **Playwright smoke** | ✅ 8/8 issues verified end-to-end (panel position, optimistic+auto-clear, dialog header, location row, card uniform layout, NR label, comment icon presence + absence) |

Waivers explicitly recorded here per `plans/README.md` "no silent waivers" rule.

---

## 5. Stage 5 → 6 → 7 audit

- **Stage 5**: 6 file rewrites + 1 search_replace for the bug fix.
- **Stage 6**: All 4 bars green or explicitly waived.
- **Stage 7**: AGENT_HANDOFF + CHANGELOG + CR_LEDGER + this plan doc + PRD all updated 2026-05-29.

CR closed cleanly.
