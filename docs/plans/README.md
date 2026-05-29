# Plans — Per-Phase Stage 4 Artefacts

> **Stage 4 outputs.** One plan doc per phase or major CR. Produced
> **after** Stage 3 (Decision & Spec Freeze) — never before. The
> existence of a plan doc is the signal that the Stage 3 → Stage 4
> approval gate has been passed by the owner.
>
> Owner: the agent assigned in `/app/memory/CR_LEDGER.md`.
> Sign-off requirement: owner must approve the locked decisions before
> any plan doc lands here.

## Index

| Phase / CR | Document | Status |
|------------|----------|--------|
| G | [phase_g_plan.md](./phase_g_plan.md) | DRAFT — Stage 3 owner approval pending |

## Authoring guide

When you start Stage 4 of a CR:

1. Confirm Stage 3 owner approval is captured in
   `/app/memory/CR_LEDGER.md` (`Approval comments` populated and
   `Approved` field set).
2. Create `phase_<X>_plan.md` (or `cr_<id>_plan.md` for non-phase CRs).
3. Fill in the 8 sections from the template below.
4. Once the plan is reviewed, Stage 5 (Implementation) begins.
5. The plan is "frozen" once Stage 5 starts. Mid-phase changes go to
   `Owner comments` in CR_LEDGER, not into this doc.

## Template structure

```
1. Source artefacts (links to discovery doc, CHANGELOG Δ entries, CRs)
2. Locked decisions summary (one-line each, citing Δ-NN)
3. Slice list (PR-sized; each slice has files + exit criteria)
4. File map (what's new, what's modified, what's removed)
5. Dependency order + parallelisability
6. Risk register snapshot (links to docs/11_migration_risks.md)
7. Test plan (matches Stage 6 minimum bar — see SOURCE_OF_TRUTH.md)
8. Stage 5 → 6 → 7 exit criteria
```

## Required minimum (per QA bar Q3a, decided 2026-05-29)

Every plan doc MUST include a §7 Test plan covering all four bars:

| Test type | Required artefact |
|---|---|
| **Lint** | `npx eslint /app/frontend/src` + `ruff /app/backend/` clean |
| **Backend pytest** | All existing tests pass + new tests for any new endpoint or behaviour |
| **Frontend unit** | Vitest/Jest tests for new hooks, stores, utilities |
| **Playwright E2E** | At least one happy-path scenario per user-facing slice + 409/error path where applicable |

If a phase is backend-only or docs-only, the plan must explicitly waive
the test types that don't apply, citing the reason. No silent waivers.
