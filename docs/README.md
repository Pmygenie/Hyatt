# Documentation Index & Navigation

> This is the index for all technical documentation under `/app/docs/`.
> For the repository entrypoint and onboarding flow, see `/app/README.md`.
> For document responsibilities and source-of-truth mapping, see `SOURCE_OF_TRUTH.md`.

---

## Governance

| Document | Purpose |
|----------|---------|
| [SOURCE_OF_TRUTH.md](./SOURCE_OF_TRUTH.md) | Document responsibilities, ownership, anti-confusion rules, 7-stage CR flow |
| [CHANGELOG.md](./CHANGELOG.md) | Approved behavioural changes (Δ entries) + implicit fixes (IF entries) |
| [CONSTRAINTS.md](./CONSTRAINTS.md) | Runtime invariants the codebase must respect (C-NN entries) |
| [discovery/](./discovery/README.md) | Per-phase Discovery & Analysis artefacts (Stage 2 outputs) |
| [plans/](./plans/README.md) | Per-phase Implementation Plans (Stage 4 outputs) |

---

## Analysis & Planning (Phase A — stable, rarely updated)

These documents capture the Flutter codebase analysis. They define the
"was" side of the migration and are the reference for feature parity.

| # | Document | Purpose |
|---|----------|---------|
| 00 | [Overview & goals](./00_overview.md) | What we are migrating and why |
| 01 | [Flutter architecture](./01_flutter_architecture_analysis.md) | Deep dive into the existing codebase |
| 02 | [Business workflows](./02_business_workflows.md) | Every user-facing workflow, step-by-step |
| 03 | [Table state machine](./03_table_state_machine.md) | States, transitions, validations, side-effects |
| 04 | [Data models](./04_data_models.md) | Every field of every entity |
| 05 | [State mgmt & timers](./05_state_management_and_timers.md) | State, rebuilds, persistence, timers |
| 06 | [Search & filtering](./06_search_filtering.md) | Logic, OR/AND semantics, edge cases |
| 07 | [Persistence & storage](./07_persistence_storage.md) | SharedPreferences keys, formats, migration mapping |
| 08 | [Reporting & export](./08_reporting_export.md) | Waiting-time reports, Excel structure |
| 09 | [Responsive UI](./09_responsive_ui.md) | Breakpoints and adaptive rules |
| 10 | [Validation rules](./10_validation_rules_and_edge_cases.md) | Every guard, every silent error |
| 11 | [Risk analysis](./11_migration_risks.md) | Risks, causes, impacts, mitigations |

---

## Architecture & Design (updated as decisions evolve)

These documents define HOW the target system is designed.
They are the source of truth for technical implementation.

| # | Document | Purpose | Source of truth for |
|---|----------|---------|---------------------|
| 12 | [React architecture](./12_react_architecture.md) | Frontend structure, state libs, component map | Frontend design |
| 13 | [Python backend architecture](./13_python_backend_architecture.md) | FastAPI layout, layering rules, provider pattern | Backend design, code structure |
| 14 | [MongoDB schema](./14_mongodb_schema.md) | Collections, indexes, BSON types, examples | DB schema |
| 15 | [API blueprint](./15_api_blueprint.md) | Every endpoint, payload, status code | API contracts |
| 16 | [Timer strategy](./16_realtime_timer_strategy.md) | Client timers + REST polling | Real-time approach |
| 17 | [Auth strategy](./17_authentication_strategy.md) | No-auth vs JWT options (deferred) | Auth design |
| 21 | [Dual-mode architecture](./21_dual_mode_architecture.md) | Local + API/POS provider pattern | Dual-mode design |
| 22 | [Card design spec](./22_card_design_spec.md) | Card layouts, colors, category coding | Card visual design |
| 23 | [Phase F dialog spec](./23_phase_f_dialog_spec.md) | TableDialog, AddDynamicTableDialog, click routing, optimistic CC | Phase F UI design |

---

## Strategy & Planning

| # | Document | Purpose |
|---|----------|---------|
| 18 | [Migration roadmap](./18_phased_migration_roadmap.md) | Phases A-K + D', deliverables, exit gates |
| 19 | [Testing strategy](./19_testing_strategy.md) | Unit / integration / E2E plan |
| 20 | [Component mapping](./20_component_mapping.md) | Flutter widget -> React component map |

---

## Testing & CI (Phase J)

| Document | Purpose |
|----------|---------|
| [CI.md](./CI.md) | CI pipeline guide — test runner configs, coverage thresholds, environment setup |
| [PHASE_J_TEST_INVENTORY.md](./PHASE_J_TEST_INVENTORY.md) | Complete test inventory & coverage traceability matrix (190 tests) |

---

## Historical / Archive

| Document | Purpose |
|----------|---------|
| [PHASE_1_SUMMARY.md](./PHASE_1_SUMMARY.md) | Executive summary of Phase A output (historical snapshot) |

---

## Quick navigation by task

| If you need to... | Read these |
|-------------------|-----------|
| Implement a backend endpoint | `15_api_blueprint.md` + `13_python_backend_architecture.md` + `03_table_state_machine.md` |
| Implement a frontend component | `12_react_architecture.md` + `20_component_mapping.md` + `09_responsive_ui.md` + `22_card_design_spec.md` |
| Set up or modify the DB | `14_mongodb_schema.md` + `07_persistence_storage.md` |
| Understand a business workflow | `02_business_workflows.md` + `03_table_state_machine.md` |
| Plan next phase | `18_phased_migration_roadmap.md` + `/app/memory/AGENT_HANDOFF.md` |
| Run tests or check CI | `CI.md` + `PHASE_J_TEST_INVENTORY.md` |
| Understand dual-mode provider | `21_dual_mode_architecture.md` + `13_python_backend_architecture.md` |
| Assess risks | `11_migration_risks.md` |
