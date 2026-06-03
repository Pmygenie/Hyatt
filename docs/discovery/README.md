# Discovery & Analysis — Per-Phase Artefacts

> **Stage 2 outputs.** One discovery doc per phase, produced **before**
> Stage 3 (Decision & Spec Freeze). Captures facts, unknowns, constraints,
> and risks investigated during phase intake.
>
> See `/app/docs/SOURCE_OF_TRUTH.md` for how this folder fits into the
> 7-stage CR governance flow.

## Index

| Phase | Document | Status |
|-------|----------|--------|
| G | [phase_g_discovery.md](./phase_g_discovery.md) | DRAFT |

## Authoring guide

When you start a new phase or any non-trivial CR:

1. Create `phase_<X>_discovery.md` (or `cr_<id>_discovery.md` for CRs).
2. Fill in §2 Facts log — verified-true assertions with evidence.
3. Fill in §3 Unknowns log — open questions, each routed to Stage 3.
4. Fill in §4 Constraints proposed — invariants the new work must respect.
5. Fill in §5 Risks discovered — additions to `docs/11_migration_risks.md`.
6. Fill in §6 Code archaeology — what exists vs. what's missing.
7. Fill in §7 Discovery checklist — the explicit "have I read X?" list.
8. Submit for Stage 3 review.

The template below is the canonical structure; copy from
`phase_g_discovery.md` and adapt.

## Template structure

```
1. Phase scope (per docs/18_phased_migration_roadmap.md)
2. Facts log
3. Unknowns log (cross-link to /app/memory/UNKNOWNS.md)
4. Constraints discovered (cross-link to /app/docs/CONSTRAINTS.md)
5. Risks discovered (cross-link to /app/docs/11_migration_risks.md)
6. Code archaeology
7. Discovery checklist
8. Suggested implementation slices (DEFERRED — written in Stage 4)
9. Stage 3 entry criteria
```
