# 11 — Migration Risks

Each risk is tagged with **cause, impact, likelihood, severity, and
mitigation**. Risks are tracked through Phase B-K (§18).

| ID | Title | Cause | Impact | Likelihood | Severity | Mitigation |
|----|-------|-------|--------|-----------|----------|-----------|
| **R-01** | Waiting sessions split across two key prefixes | `_saveWaitingTime` uses key `waiting_time_*` (line 347); `_TableDialogState.saveWaitingTime` uses `waitingtime_*` (line 3725) — different separators too (`\|` vs `:`) | Report under-counts occupied-duration sessions | High (existing bug) | Medium | **Unify** in `waiting_sessions` collection with a `type` field. Provide an importer that handles BOTH legacy formats. |
| **R-02** | Inline Clear loses occupied duration | `_clearTable` doesn't write a waiting session, unlike Reassign/Reserve-from-Occupied | Hostess loses analytics data for "tidied" tables | Medium | Low | **Preserve** by default for parity. If the customer wants this captured, write a Δ ticket. |
| **R-03** | Concurrent multi-device race | Two hostesses click "Reserve" on the same table | Last-writer-wins overwrites state silently | Medium | High | Optimistic concurrency via `version` field + `409 Conflict` + client refetch |
| **R-04** | Table-code collisions after seed | Seed script re-run with `--reset` could wipe live data; or import dataset has duplicate codes | Lost reservations | Low | Critical | Seed uses `$setOnInsert` upserts; UNIQUE index on `code`; `--reset` flag requires explicit env var |
| **R-05** | DST / NTP clock jump anomalies | Server stores UTC; client uses local time; DST jumps the displayed elapsed minutes | Display oddity for ~1h around DST | Low | Low | Use UTC everywhere; never store `Europe/<X>` local times; document for hostess training |
| **R-06** | Flutter timer rebuilds entire UI; React naïve port hammers re-renders | A literal port using `useEffect` + `setState` for every card | UI jank with 200 cards | High if implemented naïvely | High | Use Zustand selectors + single `tick` slice (§05). Don't propagate the tick through props. |
| **R-07** | XLSX export uses `MethodChannel` to native MediaStore | Cannot be ported to web; on Android the Kotlin class is outside `lib/` | Lose the Android-specific save path | Certain | Low | Replace with **streamed HTTP download** from `/api/reports/.../export?format=xlsx` (universally supported). Document in §08. |
| **R-08** | Single-user assumption baked into UI | No login, no user identifier; all state is global | Future multi-tenant migration is harder | High at v2 | Medium | `app_state` doc is structured as a singleton today; can be re-keyed `(tenant_id)` later without schema rewrite. Document hooks. |
| **R-09** | Persistence keys not durable to ID-format migration | `_migrateTableIds` rewrites `R5` → `R#005` on every startup; old waiting-session keys (`waiting_time_R5`) are *not* rewritten | Reports orphaned for old IDs | Low (already migrated in v1.0.0+1) | Low | Importer must handle both formats; produce a one-time migration log |
| **R-10** | Section ranges are hard-coded in Dart | The 5 sections are hard-coded in the grid sort logic (lines 1773-1783) | Adding a new room range requires code changes | Low | Medium | Move the section ranges to `app_state.sections` (config doc) in v2. For v1, hard-code in TS to match. |
| **R-11** | Selecting all 200 tables before breakfast and assigning a category | Single PATCH to `/api/tables/categories/bulk` with 200 IDs | Potential timeout | Low | Low | Use `update_many` with `$addToSet`; one DB op; <50ms |
| **R-12** | The "search field" rebuilds the whole tree on every keystroke | Already a performance smell in Flutter | Migration risk if naïvely ported with un-memoised filter | Medium | Medium | `useDeferredValue(searchQuery)` + memoised filter in `<TableGrid>` |
| **R-13** | `selectedMode == 'Waiting'` switches to a horizontal `ListView.builder` | Different layout primitive in Flutter | React must reproduce horizontal scroll layout | Certain | Low | `<div className="flex overflow-x-auto gap-2">` |
| **R-14** | Categories stored as a JSON object in one SharedPreferences key | Single-shot read/write | Race condition if two write paths fire close together | Low (Flutter single-thread) | Low | In migration, embed in `tables[*].categories` — atomic per-document update |
| **R-15** | Hot-reload differences | Flutter's hot-reload preserves state; React's HMR may unmount and lose Zustand non-persisted slices | Dev-only impact | Medium | Low | Use Zustand `persist` middleware for `tick` only; ignore other UI state |
| **R-16** | Dialog widget tree is 800+ lines; faithful port risks bugs | `_TableDialog` is dense | Subtle differences between Reserve/Assign/Close/Reassign | Medium | Medium | **Break into 6 leaf components** (one per state-machine action) sharing a `<DialogShell>` |
| **R-17** | `comments` are persisted on reserved tables but **cleared on Reserve** (line 3547) | The Reserve handler explicitly nulls `comments` | Easy to miss in migration; report tests must check | High if missed | Medium | §03 §4 field table is the contract; covered in §19 tests |
| **R-18** | `_handleAssign` falls back to old values when input is empty (`?? _currentTable.adult` etc.) | Saves keystrokes | Migration: backend must do the same `?? old` semantics | Certain | Low | FastAPI endpoint expects PATCH-like body where omitted fields keep old values |
| **R-19** | `_TableDialogState` works on a **copy** of the table, not the live one | Avoids mid-dialog re-render glitches | React must do the same — open dialog with a snapshot, not a live store binding | High if missed | Medium | Document in §16 the dialog state pattern |
| **R-20** | Permissions / storage prompts disappear on web | Android-only logic | Lose nothing | Certain | None | n/a |

## Risk register (open / closed)

All risks above are **OPEN** as of Phase 1. Phase B opens an action item per
risk; each is closed when the corresponding code lands + tests pass.

## Cross-cutting mitigations (apply to many risks)

1. **Reference-table-driven implementation**: §03 §4 (field lifecycle table)
   is the contract. Code reviews use it as a checklist.
2. **Playwright parity suite**: §19 tests every state transition end-to-end
   against the documented matrix.
3. **Two-stage migration**: ship Phase E (core table management) before
   Phase H (search/filter) so a single critical path is hardened first.
4. **No silent improvements**: Every Δ is logged in `/app/docs/CHANGELOG.md`
   when it lands.
