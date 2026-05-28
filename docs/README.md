# MyGenie Hostess — Migration Documentation (Phase 1)

> **Status:** Phase 1 — Analysis, Architecture & Migration Planning
> **Source stack:** Flutter (Dart) — single-user, local-only (SharedPreferences)
> **Target stack:** React (frontend) + Python / FastAPI (backend) + MongoDB (database)
> **Golden rule:** **No existing business functionality may be lost or changed during migration.**

---

## How to read this documentation

This documentation set is written so that:

1. A human engineer can onboard end-to-end without reading the Flutter source.
2. An AI agent (E1 or another) can take any future phase (B → K) and implement it
   safely without losing parity with the existing app.
3. Every claim is traceable to a specific file/line in the Flutter source
   (`lib/main.dart`, `lib/report_screen.dart`, `lib/excel_report.dart`).

### Reading order

| # | Document | Purpose |
|---|----------|---------|
| 00 | [Overview & goals](./00_overview.md) | What we are migrating and why. |
| 01 | [Flutter architecture analysis](./01_flutter_architecture_analysis.md) | Deep dive into the existing codebase. |
| 02 | [Business workflows](./02_business_workflows.md) | Every user-facing workflow with step-by-step semantics. |
| 03 | [Table state machine](./03_table_state_machine.md) | All states, transitions, validations, side-effects, timers. |
| 04 | [Data models](./04_data_models.md) | Every field of every entity, including derived values. |
| 05 | [State management & timers](./05_state_management_and_timers.md) | How state, rebuilds, persistence and timers work today. |
| 06 | [Search & filtering](./06_search_filtering.md) | Logic, OR/AND semantics, edge cases. |
| 07 | [Persistence & storage](./07_persistence_storage.md) | SharedPreferences keys, formats, migrations. |
| 08 | [Reporting & export](./08_reporting_export.md) | Waiting-time reports, Excel structure, future CSV/PDF. |
| 09 | [Responsive UI behavior](./09_responsive_ui.md) | All breakpoints and adaptive rules. |
| 10 | [Validation rules & edge cases](./10_validation_rules_and_edge_cases.md) | Every guard, every silent error. |
| 11 | [Risk analysis](./11_migration_risks.md) | Risks, causes, impacts, mitigations. |
| 12 | [Recommended React architecture](./12_react_architecture.md) | Folder structure, state libs, component map. |
| 13 | [Recommended Python backend architecture](./13_python_backend_architecture.md) | FastAPI layout, controllers, services. |
| 14 | [MongoDB schema design](./14_mongodb_schema.md) | Collections, indexes, BSON types. |
| 15 | [REST API blueprint](./15_api_blueprint.md) | Every endpoint, payload, status code. |
| 16 | [Real-time / timer strategy](./16_realtime_timer_strategy.md) | Client-side timers + REST polling (per user decision). |
| 17 | [Authentication strategy](./17_authentication_strategy.md) | Two options (no-auth vs. JWT) — decision deferred. |
| 18 | [Phased migration roadmap](./18_phased_migration_roadmap.md) | Phases A → K with checkpoints. |
| 19 | [Testing strategy](./19_testing_strategy.md) | Unit / integration / E2E plan. |
| 20 | [Component mapping (Flutter → React)](./20_component_mapping.md) | Direct widget → component map. |

### Cross-cutting commitments

- **Feature parity** is enforced through reference-level traceability tables in
  every document (`lib/main.dart:NNN` → React/FastAPI counterpart).
- **No business logic changes** are proposed without an explicit "Δ" marker and a
  rationale; defaults always preserve the Flutter behavior.
- **MongoDB-friendly IDs**: all `ObjectId`s are returned as strings via Pydantic
  `BeforeValidator`, per the codebase MongoDB adherence guideline.
- **Migration is incremental**: Phase B-K can ship independently; the Flutter app
  remains the source of truth until cut-over.

### What this Phase 1 does NOT include

- ❌ Any backend code or React scaffolding (deferred per user choice).
- ❌ Any decision on authentication (documented both ways, decision deferred).
- ❌ Removal/simplification of any existing feature.
- ❌ Real-time WebSockets (user chose client timers + REST polling).

### Phase 1 user-confirmed choices (from intake)

| # | Question | Decision |
|---|----------|----------|
| 1 | Flutter source available? | Yes — `https://github.com/Pmygenie/Hyatt.git` branch `NR_section` |
| 2 | Phase 1 deliverable | **Documentation only** |
| 3 | Auth & multi-user | **Defer** — document both options |
| 4 | Timers / real-time | **Client-side timers + REST polling** |
| 5 | Reporting/export | **Keep Excel** + **add CSV + PDF** |

---

## Approval gate

Per the problem statement, implementation does **not** start automatically.
Once you have reviewed this Phase 1 documentation set, please reply with one of:

- ✅ **Approve & proceed to Phase B** (architecture scaffolding)
- 🟡 **Approve with changes** — list them
- 🔁 **Request additional analysis** on a specific area

Until then, no migration code is written.
