# Source of Truth & Document Responsibilities

> This document defines the purpose, ownership, and boundaries of every
> major document in the repository. It prevents documentation confusion,
> duplicated responsibilities, and conflicting references.

---

## Document hierarchy

```
TIER 1 — ENTRYPOINT
  /app/README.md                    Repository entrypoint + onboarding flow

TIER 2 — CORE LIVING DOCUMENTS
  /app/memory/PRD.md                Product baseline (WHAT to build)
  /app/memory/AGENT_HANDOFF.md      Operational continuity (WHERE we are)

TIER 3 — GOVERNANCE
  /app/docs/SOURCE_OF_TRUTH.md      This file (document responsibilities)
  /app/docs/CHANGELOG.md            Approved behavioral changes

TIER 4 — REFERENCE (stable, long-term)
  /app/docs/00-11                   Analysis & planning docs
  /app/docs/12-17                   Architecture & design docs
  /app/docs/18                      Migration roadmap
  /app/docs/19-21                   Testing, mapping, dual-mode arch
```

---

## Document responsibility matrix

### 1. `/app/README.md` — Repository Entrypoint

| Attribute | Value |
|-----------|-------|
| **Purpose** | First thing any agent or human reads. Navigation hub. |
| **Contains** | Project overview, current migration status, onboarding flow, repo structure, quick links |
| **Does NOT contain** | Implementation details, architecture deep-dives, task tracking |
| **Updated when** | Migration status changes (phase completion), repo structure changes |
| **Source of truth for** | Onboarding flow, reading order, repository map |

### 2. `/app/memory/PRD.md` — Product Requirements Document

| Attribute | Value |
|-----------|-------|
| **Purpose** | Living product baseline. Defines WHAT the product does and must do. |
| **Contains** | Original problem statement, user personas, core requirements, user-confirmed choices, architecture summary (brief), prioritized backlog (P0/P1/P2), acceptance criteria, risk summary |
| **Does NOT contain** | Implementation progress, current tasks, blockers, operational state, detailed architecture |
| **Updated when** | New requirements confirmed, backlog priorities change, user approves new behavior |
| **Source of truth for** | Business logic, product behavior, feature expectations, workflow definitions, migration constraints, backlog priorities |

### 3. `/app/memory/AGENT_HANDOFF.md` — Operational Continuity

| Attribute | Value |
|-----------|-------|
| **Purpose** | Short-term operational state. Tells the next agent exactly where to pick up. |
| **Contains** | Current phase, active/completed tasks, pending work, blockers, latest decisions, warnings, immediate next steps, files in focus, implementation log |
| **Does NOT contain** | Product requirements, architecture specs, API contracts |
| **Updated when** | Every finish checkpoint, every phase transition, every significant decision |
| **Source of truth for** | Implementation progress, current working state, active tasks, blockers, immediate priorities |

### 4. `/app/docs/CHANGELOG.md` — Decision & Change Log

| Attribute | Value |
|-----------|-------|
| **Purpose** | Track all approved behavioral changes (deltas from Flutter parity) and important architectural decisions. |
| **Contains** | Numbered delta entries with: reason, Flutter behavior (was), migration behavior (is), risk links. Implicit fixes (bug corrections). |
| **Does NOT contain** | Implementation details, task status, architecture specs |
| **Updated when** | A behavioral change is approved, an architectural decision deviates from original plan |
| **Source of truth for** | Approved behavioral changes, deliberate deviations from parity |

### 5. `/app/docs/18_phased_migration_roadmap.md` — Migration Strategy

| Attribute | Value |
|-----------|-------|
| **Purpose** | Phase planning and execution strategy. |
| **Contains** | Phase definitions (A-K + D'), deliverables per phase, validation criteria, exit gates, dependency order, Gantt sketch |
| **Does NOT contain** | Current progress (that's AGENT_HANDOFF), product requirements (that's PRD) |
| **Updated when** | New phase added, phase scope changes, exit criteria updated |
| **Source of truth for** | Migration phases, phase sequencing, deliverables, exit criteria |

### 6. Architecture documents (`/app/docs/12-17, 21`)

| Attribute | Value |
|-----------|-------|
| **Purpose** | System design and technical decisions. |
| **Specific docs** | |
| `12_react_architecture.md` | Frontend architecture |
| `13_python_backend_architecture.md` | Backend architecture, layering rules, provider pattern |
| `14_mongodb_schema.md` | Collections, indexes, BSON types, example documents |
| `15_api_blueprint.md` | Every endpoint, payload, status code, error model |
| `16_realtime_timer_strategy.md` | Timer and polling strategy |
| `17_authentication_strategy.md` | Auth options (deferred) |
| `21_dual_mode_architecture.md` | Local vs API/POS dual-mode provider pattern |
| `22_card_design_spec.md` | Card layouts, colors, category color coding, visual parity spec |
| **Does NOT contain** | Implementation progress, task status, operational state |
| **Updated when** | Architecture decisions change, new patterns introduced |
| **Source of truth for** | Technical design, module responsibilities, API contracts, DB schema |

### 7. Analysis documents (`/app/docs/00-11`)

| Attribute | Value |
|-----------|-------|
| **Purpose** | Flutter analysis, business workflow documentation, risk register. These are the "understanding" layer — created in Phase A and mostly stable. |
| **Updated when** | Rarely. Only if Flutter source analysis was incorrect. |
| **Source of truth for** | Flutter behavior (the "was" side), business workflows, validation rules, edge cases, risks |

### 8. `/app/docs/19-20` — Testing & Mapping

| Attribute | Value |
|-----------|-------|
| **Purpose** | Testing strategy and Flutter-to-React component mapping. |
| **Updated when** | Testing approach changes, new components mapped |
| **Source of truth for** | Test plan, component correspondence |

---

## Source-of-truth mapping

| Question | Authoritative document |
|----------|----------------------|
| What is this product supposed to do? | `PRD.md` |
| What behaviors must be preserved? | `PRD.md` + `docs/03_table_state_machine.md` |
| What business logic is critical? | `PRD.md` + `docs/02_business_workflows.md` |
| What are the API contracts? | `docs/15_api_blueprint.md` |
| What is the DB schema? | `docs/14_mongodb_schema.md` |
| What is the backend architecture? | `docs/13_python_backend_architecture.md` |
| What is the frontend architecture? | `docs/12_react_architecture.md` |
| What should cards look like? | `docs/22_card_design_spec.md` |
| How does dual-mode work? | `docs/21_dual_mode_architecture.md` |
| What are the migration phases? | `docs/18_phased_migration_roadmap.md` |
| What phase are we in? | `AGENT_HANDOFF.md` |
| What was completed? | `AGENT_HANDOFF.md` |
| What should the next agent do? | `AGENT_HANDOFF.md` |
| What changes were approved? | `docs/CHANGELOG.md` |
| What are the backlog priorities? | `PRD.md` section 6 |
| What risks exist? | `docs/11_migration_risks.md` |
| What test credentials exist? | `memory/test_credentials.md` |

---

## Anti-confusion rules

1. **No duplicated status tracking**: Implementation progress lives ONLY in `AGENT_HANDOFF.md`. PRD.md tracks backlog priorities (what's left), not progress (what's done).

2. **No architecture in operational docs**: `AGENT_HANDOFF.md` may reference architecture docs but must NOT contain architectural specifications.

3. **No operational state in architecture docs**: Architecture docs (12-21) describe HOW the system works, not what tasks are pending.

4. **No conflicting task status**: If a task is marked complete, it should be in `AGENT_HANDOFF.md` implementation log. PRD.md backlog should have it checked off.

5. **Single owner per concern**: Every piece of information has exactly one authoritative location. Other documents may reference it but must not duplicate it.

6. **Decision trail**: Every approved behavioral change is logged in `CHANGELOG.md`. Architecture decisions are in the relevant architecture doc. Neither is duplicated elsewhere.

---

## Document lifecycle

| Document | Stability | Update frequency |
|----------|-----------|-----------------|
| `README.md` | Medium | Per phase completion |
| `PRD.md` | High | When requirements change |
| `AGENT_HANDOFF.md` | Low (evolves fast) | Every agent handoff / finish checkpoint |
| `CHANGELOG.md` | High (append-only) | When deltas approved |
| Roadmap (18) | Medium | When phases change |
| Architecture (12-17, 21) | High | When design decisions change |
| Analysis (00-11) | Very high (frozen) | Rarely (only to correct errors) |
| Testing/Mapping (19-20) | Medium | When strategy changes |
