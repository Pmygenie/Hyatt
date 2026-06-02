# Phase J — Complete Test Inventory & Coverage Matrix

> **Status**: Reference document for CR-0029 (Phase J — Testing & Validation)
> **Generated**: 2026-01-XX from codebase analysis of Phases A–I

---

## Table of Contents

1. [Backend Test Inventory](#1-backend-test-inventory)
2. [Frontend Unit Test Inventory](#2-frontend-unit-test-inventory)
3. [Playwright E2E Inventory](#3-playwright-e2e-inventory)
4. [Coverage Traceability Matrix](#4-coverage-traceability-matrix)
5. [CI Requirements](#5-ci-requirements)
6. [Exit Criteria](#6-exit-criteria)

---

## 1. Backend Test Inventory

### 1.1 Existing Tests (Phase C — already authored & passing)

| File | Tests | Count |
|------|-------|-------|
| `backend/tests/test_seed.py` | seed_creates_177_tables, seed_section_distribution, seed_codes_are_canonical, seed_singleton_app_state, seed_idempotent, indexes_present, unique_code_constraint, schema_validator_rejects_bad_status | 8 |
| `backend/tests/test_repositories.py` | tables_repo_count, tables_repo_get_by_code_roundtrip, tables_repo_missing, tables_repo_list_all_sorted, tables_repo_upsert_dynamic, app_state_repo_get_default, app_state_repo_patch, app_state_repo_ensure_default_idempotent, waiting_sessions_insert_and_query, waiting_sessions_rejects_zero_seconds | 10 |
| **Total existing** | | **18** |

### 1.2 New Tests Required

---

#### 1.2.1 `backend/tests/test_state_machine.py` — State Machine Transitions

Every mutator endpoint tested for happy path + wrong-state rejection.

| # | Scenario | Endpoint | Precondition | Expected Status | Side Effects | Constraint |
|---|----------|----------|-------------|-----------------|--------------|------------|
| SM-01 | Reserve: available → reserved | `POST /api/tables/{code}/reserve` | status=available | 200 | `status` becomes `reserved`, `waiting_start_time` set (ISO UTC), `reservation_time` set (ISO UTC), `version` incremented | C-07, C-15, C-19, C-20 |
| SM-02 | Reserve: wrong state (reserved) | `POST /api/tables/{code}/reserve` | status=reserved | 409 | No mutation | — |
| SM-03 | Reserve: wrong state (occupied) | `POST /api/tables/{code}/reserve` | status=occupied | 409 | No mutation | — |
| SM-04 | Assign: available → occupied | `POST /api/tables/{code}/assign` | status=available | 200 | `status` becomes `occupied`, `occupied_time` set, `items=0`, `bill_amount="₹0"`, NO waiting_session written | C-07, C-19 |
| SM-05 | Assign: reserved → occupied | `POST /api/tables/{code}/assign` | status=reserved | 200 | `status` becomes `occupied`, `waiting_start_time` cleared, `waiting_sessions` doc inserted (type=`waiting`, seconds > 0) | C-06, C-07, C-15 |
| SM-06 | Assign: wrong state (occupied) | `POST /api/tables/{code}/assign` | status=occupied | 409 | No mutation | — |
| SM-07 | Close: reserved → available | `POST /api/tables/{code}/close` | status=reserved, body.comments="no show" | 200 | `status` becomes `available`, fields cleared, NO waiting_session | C-07 |
| SM-08 | Close: missing comment | `POST /api/tables/{code}/close` | status=reserved, body.comments="" | 422 | No mutation | — |
| SM-09 | Close: wrong state (available) | `POST /api/tables/{code}/close` | status=available | 409 | No mutation | — |
| SM-10 | Close: wrong state (occupied) | `POST /api/tables/{code}/close` | status=occupied | 409 | No mutation | — |
| SM-11 | Clear: occupied → available | `POST /api/tables/{code}/clear` | status=occupied | 200 | `status` becomes `available`, fields cleared, NO waiting_session written (R-02 preserved) | C-07 |
| SM-12 | Clear: wrong state (available) | `POST /api/tables/{code}/clear` | status=available | 409 | No mutation | — |
| SM-13 | Clear: wrong state (reserved) | `POST /api/tables/{code}/clear` | status=reserved | 409 | No mutation | — |
| SM-14 | Reassign: occupied → occupied | `POST /api/tables/{code}/reassign` | status=occupied | 200 | `occupied_time` reset, `waiting_sessions` doc inserted (type=`occupied`), `version` incremented | C-07 |
| SM-15 | Reassign: wrong state (available) | `POST /api/tables/{code}/reassign` | status=available | 409 | No mutation | — |
| SM-16 | Reassign: wrong state (reserved) | `POST /api/tables/{code}/reassign` | status=reserved | 409 | No mutation | — |
| SM-17 | Reserve-from-occupied: occupied → reserved | `POST /api/tables/{code}/reserve-from-occupied` | status=occupied | 200 | `status` becomes `reserved`, `waiting_sessions` doc inserted (type=`occupied`), `waiting_start_time` set, `occupied_time` cleared | C-07, C-15 |
| SM-18 | Reserve-from-occupied: wrong state (available) | `POST /api/tables/{code}/reserve-from-occupied` | status=available | 409 | No mutation | — |
| SM-19 | Reserve-from-occupied: wrong state (reserved) | `POST /api/tables/{code}/reserve-from-occupied` | status=reserved | 409 | No mutation | — |

**Field lifecycle assertions** (per doc 03 §4, for each happy-path test):

| SM-XX | After Reserve | `guests=from_body`, `adult=from_body`, `children=from_body`, `reservation_time=ISO`, `waiting_start_time=ISO`, `comments=null`, `occupied_time=null`, `items=null`, `bill_amount=null` |
|---|---|---|
| SM-XX | After Assign (from reserved) | `occupied_time=ISO`, `waiting_start_time=null`, `waiting_time=null`, `items=0`, `bill_amount="₹0"`, `elapsed_time` present |
| SM-XX | After Close | All guest/timing fields → `null`, `status=available` |
| SM-XX | After Clear | All guest/timing fields → `null`, `status=available` |

**Count: 19 tests**

---

#### 1.2.2 `backend/tests/test_state_machine.py` — Optimistic Concurrency

| # | Scenario | Expected |
|---|----------|----------|
| OCC-01 | Reserve with correct `If-Match` version | 200, version incremented |
| OCC-02 | Reserve with stale `If-Match` version | 409 (stale_or_invalid_state) |
| OCC-03 | Assign with stale version after concurrent reserve | 409 |

**Count: 3 tests**

---

#### 1.2.3 `backend/tests/test_concurrency.py` — Race Conditions

| # | Scenario | Expected |
|---|----------|----------|
| CONC-01 | Two concurrent `reserve` on same available table | Exactly one 200, one 409 |
| CONC-02 | Two concurrent `assign` on same reserved table | Exactly one 200, one 409 |
| CONC-03 | `reserve` + `clear` on same occupied table simultaneously | At most one succeeds |

**Count: 3 tests**

---

#### 1.2.4 `backend/tests/test_dynamic_tables.py` — Dynamic Table Lifecycle

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| DYN-01 | Create with empty name → auto-names `WC-1` | `POST /api/tables/dynamic` | 201, code starts with `WC-` |
| DYN-02 | Create with custom name `Bar-1` | `POST /api/tables/dynamic` | 201, code=`Bar-1`, `is_dynamic=true` |
| DYN-03 | Create duplicate code → 409 | `POST /api/tables/dynamic` | 409 (code_conflict) |
| DYN-04 | Clear dynamic occupied table → table deleted | `POST /api/tables/{code}/clear` | 200, `GET /api/tables/{code}` → 404 |
| DYN-05 | Close dynamic reserved table → table deleted | `POST /api/tables/{code}/close` | 200, `GET /api/tables/{code}` → 404 |
| DYN-06 | Reset deletes all dynamic tables | `POST /api/app/reset` | All `is_dynamic=true` tables gone |
| DYN-07 | Auto-naming increments: create WC-1, delete, create → WC-2 | Sequence | Second creation is `WC-2` (not re-using `WC-1`) |

**Count: 7 tests**

---

#### 1.2.5 `backend/tests/test_app_state.py` — App State Endpoints

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| AS-01 | Get default state | `GET /api/app/state` | 200, `breakfast_started=false`, empty arrays |
| AS-02 | Patch selected_tables | `PATCH /api/app/state` | 200, updated `selected_tables` |
| AS-03 | Patch active_category_filters | `PATCH /api/app/state` | 200, updated filters |
| AS-04 | Start breakfast | `POST /api/app/start-breakfast` | 200, `breakfast_started=true`, `selected_tables=[]` |
| AS-05 | Start breakfast is idempotent | `POST /api/app/start-breakfast` ×2 | Second call still 200, no error |
| AS-06 | Reset: tables → available, dynamics removed, sessions PRESERVED | `POST /api/app/reset` | C-06: `waiting_sessions` count unchanged |
| AS-07 | Reset: app_state cleared | `POST /api/app/reset` | `breakfast_started=false`, arrays empty |
| AS-08 | Reset: version preserved (tables not re-created) | `POST /api/app/reset` | Table version incremented, not reset to 0 |

**Count: 8 tests**

---

#### 1.2.6 `backend/tests/test_categories.py` — Bulk Categories

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| CAT-01 | Add VIP to 3 tables | `POST /api/tables/categories/bulk` | `matched=3, modified=3` |
| CAT-02 | Add VIP again (idempotent) | `POST /api/tables/categories/bulk` | `matched=3, modified=0` |
| CAT-03 | Remove VIP | `POST /api/tables/categories/bulk` | `modified=3`, categories empty |
| CAT-04 | Add multiple categories to same table | Two calls | Both categories present |
| CAT-05 | Bulk update with invalid code in list | | Valid codes updated, invalid ignored |

**Count: 5 tests**

---

#### 1.2.7 `backend/tests/test_admin_crud.py` — Admin CRUD (Phase D')

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| CRUD-01 | Create permanent table | `POST /api/tables` | 201, `is_dynamic=false`, `categories=[]` |
| CRUD-02 | Create with duplicate code | `POST /api/tables` | 409 (code_conflict) |
| CRUD-03 | Update section/sort_order | `PUT /api/tables/{code}` | 200, only metadata changed |
| CRUD-04 | Update non-existent table | `PUT /api/tables/NOPE` | 404 |
| CRUD-05 | Delete available table | `DELETE /api/tables/{code}` | 204 |
| CRUD-06 | Delete occupied table without force | `DELETE /api/tables/{code}` | 409 |
| CRUD-07 | Delete occupied table with ?force=true | `DELETE /api/tables/{code}?force=true` | 204 |
| CRUD-08 | Delete non-existent table | `DELETE /api/tables/NOPE` | 404 |

**Count: 8 tests**

---

#### 1.2.8 `backend/tests/test_bulk_import.py` — CSV/XLSX Import

| # | Scenario | Expected |
|---|----------|----------|
| IMP-01 | Valid CSV with code, section, sort_order | `imported=N, updated=0, errors=[]` |
| IMP-02 | Valid XLSX file | Same as IMP-01 |
| IMP-03 | CSV with existing codes → upsert (update metadata only) | `updated=N` (status/version untouched) |
| IMP-04 | CSV missing required `code` column | 422 |
| IMP-05 | CSV with `is_dynamic` column (forbidden) | Column ignored or error |
| IMP-06 | CSV with invalid rows (empty code) | `errors` array populated, valid rows imported |
| IMP-07 | Unsupported file format (.txt) | 422 |

**Count: 7 tests**

---

#### 1.2.9 `backend/tests/test_reports.py` — Report Aggregation

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| RPT-01 | Current-date with seeded sessions | `GET /api/reports/current-date` | `rows` array, correct `avg/max/min` in `summary` |
| RPT-02 | Current-date with no sessions in range | Same | Empty `rows`, zeroed summary |
| RPT-03 | Day-wise with seeded sessions | `GET /api/reports/day-wise` | `days` array with correct per-day aggregates |
| RPT-04 | Date range `from > to` → auto-swapped (not error) | Same | 200, swapped internally |
| RPT-05 | Invalid date format | Same | 422 |
| RPT-06 | `type=waiting` filter (default) — excludes occupied sessions | Same | Only `type="waiting"` sessions in aggregate |
| RPT-07 | `type=occupied` filter | Same | Only `type="occupied"` sessions |
| RPT-08 | `type=all` filter | Same | Both types included |
| RPT-09 | `type=garbage` → 422 literal_error | Same | 422 |
| RPT-10 | IST timezone boundary: 1 AM IST event (19:30 UTC prev day) | Same | Event appears under correct IST date, not UTC date (C-26) |
| RPT-11 | Legacy docs without `type` field → treated as `"waiting"` | Same | Included in `type=waiting` aggregate |

**Count: 11 tests**

---

#### 1.2.10 `backend/tests/test_exports.py` — Export Verification

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| EXP-01 | XLSX export: current-date | `GET /api/reports/current-date/export?format=xlsx` | 200, bytes start with `PK\x03\x04` (ZIP magic), Content-Disposition header |
| EXP-02 | CSV export: current-date | `GET /api/reports/current-date/export?format=csv` | 200, valid CSV parseable text |
| EXP-03 | PDF export: current-date | `GET /api/reports/current-date/export?format=pdf` | 200, bytes start with `%PDF-` |
| EXP-04 | XLSX export: day-wise | `GET /api/reports/day-wise/export?format=xlsx` | 200, ZIP magic |
| EXP-05 | CSV export: day-wise | `GET /api/reports/day-wise/export?format=csv` | 200, valid CSV |
| EXP-06 | PDF export: day-wise | `GET /api/reports/day-wise/export?format=pdf` | 200, `%PDF-` magic |
| EXP-07 | Export inherits `type` filter | `?type=occupied&format=xlsx` | Only occupied sessions in export |

**Count: 7 tests**

---

#### 1.2.11 `backend/tests/test_queries.py` — Table Query Endpoints

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| QRY-01 | List all tables (unfiltered) | `GET /api/tables` | 200, count=177 (post-seed) |
| QRY-02 | Filter by status=available | `GET /api/tables?status=available` | 200, all returned have status `available` |
| QRY-03 | Filter by category=vip | `GET /api/tables?category=vip` | 200, all returned have `vip` in categories |
| QRY-04 | Filter by is_dynamic=true | `GET /api/tables?is_dynamic=true` | 200, all returned are dynamic |
| QRY-05 | Search by code_contains=12 | `GET /api/tables?code_contains=12` | 200, all codes contain "12" |
| QRY-06 | Get single table by code | `GET /api/tables/R%23012` | 200, correct table doc |
| QRY-07 | Get non-existent table | `GET /api/tables/R%23999` | 404 |

**Count: 7 tests**

---

#### 1.2.12 `backend/tests/test_health.py` — Health Endpoint

| # | Scenario | Endpoint | Expected |
|---|----------|----------|----------|
| HLT-01 | Health check with DB running | `GET /api/healthz` | 200, `{"status": "ok"}` |

**Count: 1 test**

---

#### 1.2.13 `backend/tests/test_datetime_contract.py` — Contract Invariants (C-19, C-20)

| # | Scenario | Expected |
|---|----------|----------|
| DT-01 | After reserve, `waiting_start_time` in response has UTC offset (`Z` or `+00:00`) | Assert regex `[Z\+]` in ISO string |
| DT-02 | After assign, `occupied_time` has UTC offset | Same |
| DT-03 | After reserve, `reservation_time` is ISO instant (NOT pre-formatted `"H:MM AM"`) | Assert ISO-8601 pattern, not clock string |
| DT-04 | `created_at` and `updated_at` have UTC offset | Same |

**Count: 4 tests**

---

#### 1.2.14 `backend/tests/test_provider_architecture.py` — Architectural Invariant (C-01)

| # | Scenario | Expected |
|---|----------|----------|
| ARCH-01 | `services/tables_service.py` does NOT import `motor` | Static import-graph assertion (grep/AST check) |
| ARCH-02 | `services/app_state_service.py` does NOT import `motor` | Same |
| ARCH-03 | `services/categories_service.py` does NOT import `motor` | Same |
| ARCH-04 | `services/reports_service.py` — exception (direct repo access is acceptable for read-only aggregation) | Document as known exception |

**Count: 3 tests (+ 1 documented exception)**

---

### 1.3 Backend Test Summary

| Test File | New Tests | Existing | Total |
|-----------|-----------|----------|-------|
| test_seed.py | 0 | 8 | 8 |
| test_repositories.py | 0 | 10 | 10 |
| test_state_machine.py | 22 | 0 | 22 |
| test_concurrency.py | 3 | 0 | 3 |
| test_dynamic_tables.py | 7 | 0 | 7 |
| test_app_state.py | 8 | 0 | 8 |
| test_categories.py | 5 | 0 | 5 |
| test_admin_crud.py | 8 | 0 | 8 |
| test_bulk_import.py | 7 | 0 | 7 |
| test_reports.py | 11 | 0 | 11 |
| test_exports.py | 7 | 0 | 7 |
| test_queries.py | 7 | 0 | 7 |
| test_health.py | 1 | 0 | 1 |
| test_datetime_contract.py | 4 | 0 | 4 |
| test_provider_architecture.py | 3 | 0 | 3 |
| **TOTAL** | **93** | **18** | **111** |

---

## 2. Frontend Unit Test Inventory

### 2.1 Utility Functions

#### `frontend/src/utils/formatRoomId.js` — `formatRoomId.test.js`

| # | Function | Input | Expected Output | Edge Case? |
|---|----------|-------|-----------------|------------|
| FMT-01 | `formatRoomId` | `"5"` | `"R#005"` | — |
| FMT-02 | `formatRoomId` | `"12"` | `"R#012"` | — |
| FMT-03 | `formatRoomId` | `"012"` | `"R#012"` | Leading zeros |
| FMT-04 | `formatRoomId` | `"R#012"` | `"R#012"` | Already formatted |
| FMT-05 | `formatRoomId` | `"wc-1"` | `"WC-1"` | Non-numeric → uppercase |
| FMT-06 | `formatRoomId` | `""` | `""` | Empty |
| FMT-07 | `formatRoomId` | `null` | `""` | Null |
| FMT-08 | `formatRoomId` | `"0"` | `"R#000"` | Zero |
| FMT-09 | `extractNumber` | `"R#005"` | `5` | — |
| FMT-10 | `extractNumber` | `"WC-1"` | `1` | Dynamic table |
| FMT-11 | `extractNumber` | `"RM12A"` | `12` | Mixed alphanumeric |
| FMT-12 | `extractNumber` | `null` | `0` | Null |
| FMT-13 | `extractNumber` | `"abc"` | `0` | No digits |

**Count: 13 tests**

---

#### `frontend/src/utils/time.js` — `time.test.js`

| # | Function | Input | Expected | Edge Case? |
|---|----------|-------|----------|------------|
| TM-01 | `formatElapsedMin` | `occupiedTime` 5 min ago | `"5 Min"` | — |
| TM-02 | `formatElapsedMin` | `occupiedTime` 0 min ago | `"0 Min"` | Zero elapsed |
| TM-03 | `formatElapsedMin` | `null` | `null` | Missing |
| TM-04 | `formatElapsedMin` | future timestamp | `"0 Min"` | CR-0013a floor-at-zero |
| TM-05 | `formatWaiting` | `waitingStartTime` 45s ago | `"45s"` | Under 1 min |
| TM-06 | `formatWaiting` | `waitingStartTime` 90s ago | `"1 Min 30s"` | Over 1 min |
| TM-07 | `formatWaiting` | `waitingStartTime` 0s ago | `"0s"` | Zero |
| TM-08 | `formatWaiting` | `null` | `null` | Missing |
| TM-09 | `formatWaiting` | future timestamp | `"0s"` | CR-0013a floor-at-zero |
| TM-10 | `formatClockTime` | `"2026-01-01T14:17:00Z"` | `"2:17 PM"` (local) | PM formatting |
| TM-11 | `formatClockTime` | `null` | `null` | Missing |
| TM-12 | `parseServerInstant` (via public API) | naive ISO `"2026-01-01T08:00:00"` | Treated as UTC (Z appended) | C-19 defensive guard |
| TM-13 | `parseServerInstant` | ISO with `+00:00` | Trusted as-is | — |
| TM-14 | `parseServerInstant` | ISO with `Z` | Trusted as-is | — |
| TM-15 | `formatReservationTime` | same as `formatClockTime` | delegates correctly | — |

**Count: 15 tests**

---

#### `frontend/src/utils/fmtTime.js` — `fmtTime.test.js`

| # | Function | Input | Expected |
|---|----------|-------|----------|
| FT-01 | `fmtTime` | `0` | `"0s"` |
| FT-02 | `fmtTime` | `59` | `"59s"` |
| FT-03 | `fmtTime` | `60` | `"1m 0s"` |
| FT-04 | `fmtTime` | `3661` | `"1h 1m 1s"` |
| FT-05 | `fmtTime` | `null` | `"0s"` |
| FT-06 | `fmtTime` | negative | `"0s"` (floor at 0) |
| FT-07 | `todayIso` | — | `YYYY-MM-DD` format |
| FT-08 | `daysAgoIso` | `7` | 7 days before today |
| FT-09 | `displayDate` | `"2026-01-15"` | `"15/1/2026"` |
| FT-10 | `displayDate` | `null` | `""` |
| FT-11 | `fmtClock` | ISO string | `"H:MM AM/PM"` format |

**Count: 11 tests**

---

#### `frontend/src/utils/categories.js` — `categories.test.js`

| # | Function | Input | Expected |
|---|----------|-------|----------|
| CAT-U-01 | `getCardColors` | `["vip"]` | `{background: "#C8E6C9", border: "#4CAF50"}` |
| CAT-U-02 | `getCardColors` | `["email"]` | `{background: "#FFE0B2", border: "#FF9800"}` |
| CAT-U-03 | `getCardColors` | `["complain"]` | `{background: "#FFF9C4", border: "#FFEB3B"}` |
| CAT-U-04 | `getCardColors` | `["email", "vip"]` | VIP wins (priority) → green |
| CAT-U-05 | `getCardColors` | `[]` | `{background: "#F5F5F5", border: "#E0E0E0"}` (no category) |
| CAT-U-06 | `getCardColors` | `null` | No-category default |
| CAT-U-07 | `getCategoryDots` | `["vip", "complain"]` | 2 dots: green + yellow, in priority order |
| CAT-U-08 | `getCategoryDots` | `[]` | Empty array |

**Count: 8 tests**

---

#### `frontend/src/utils/sections.js` — `sections.test.js`

| # | Function | Input | Expected |
|---|----------|-------|----------|
| SEC-01 | `bucketBySection` | table with `section=0` | Goes to `sections[0]` |
| SEC-02 | `bucketBySection` | table with `section=null` (dynamic) | Goes to `dynamic` array |
| SEC-03 | `bucketBySection` | mix of 5 sections + dynamics | Correct distribution |

**Count: 3 tests**

---

#### `frontend/src/utils/responsive.js` — `responsive.test.js`

| # | Function | Width | Orientation | Expected Cols |
|---|----------|-------|------------|---------------|
| RSP-01 | `computeCols` | 360 | portrait | 3 |
| RSP-02 | `computeCols` | 480 | portrait | 4 |
| RSP-03 | `computeCols` | 600 | portrait | 5 |
| RSP-04 | `computeCols` | 840 | portrait | 6 |
| RSP-05 | `computeCols` | 1200 | portrait | 7 |
| RSP-06 | `computeCols` | 500 | landscape | 4 |
| RSP-07 | `computeCols` | 600 | landscape | 6 |
| RSP-08 | `computeCols` | 900 | landscape | 8 |
| RSP-09 | `computeCols` | 1200 | landscape | 10 |
| RSP-10 | `computeCols` | 1600 | landscape | 12 |
| RSP-11 | `computeCols` | 2000 | landscape | 14 |
| RSP-12 | `computeCols` | 300 | portrait | 2 |

**Count: 12 tests**

---

### 2.2 Hooks

#### `frontend/src/hooks/useFilteredTables.js` — `filtering.test.js`

These are the 9 test cases mandated in doc 06 §9, plus additional edge cases:

| # | Scenario | Setup | Expected |
|---|----------|-------|----------|
| FIL-01 | Empty search + null mode + no filters | All 177 tables | All shown |
| FIL-02 | Search `"12"` | 177 tables, all available | Matches R#012, R#112, R#120-R#129, R#212, R#312, R#412 → 15 results |
| FIL-03 | Search `"wc"` (case-insensitive) | 177 + WC-1, WC-2 dynamic | Only WC-* tables matched |
| FIL-04 | Waiting mode + VIP filter | 3 reserved (2 VIP, 1 untagged) | 2 VIP reserved tables, sorted by `waiting_start_time` ASC |
| FIL-05 | Seated mode + email + complain | 3 occupied (email, complain, untagged) | 2 tables (OR logic), untagged hidden |
| FIL-06 | Reset clears chips → all available | After reset | All 177 available visible |
| FIL-07 | NR section only when `breakfastStarted && dynamic.length > 0` | Various combos | Boolean check |
| FIL-08 | NR header label only when `selectedMode === null` | Mode set vs null | Visibility check |
| FIL-09 | "Add Extra Table" visible only when `breakfastStarted && selectedMode === null` | Various combos | Boolean check |
| FIL-10 | Search `"0"` matches many (edge case from doc 06) | 177 tables | Large result set (contains-match) |
| FIL-11 | Search `"r"` matches all regular tables | 177 tables | 177 results |
| FIL-12 | "All" mode sort: (statusPriority, extractNumber) within section | Mixed statuses | C-24 verified |
| FIL-13 | Waiting mode sort: `waiting_start_time` ASC | Multiple reserved | C-23: oldest first |
| FIL-14 | Category filter only applies when `breakfastStarted=true` | Pre-breakfast, filters set | All shown (filter ignored) |

**Count: 14 tests**

---

### 2.3 Stores

#### `frontend/src/store/useAppStore.js` — `useAppStore.test.js`

| # | Action/Reducer | Input | Expected |
|---|----------------|-------|----------|
| STO-01 | `setTables` | Array of 3 tables | `tables` map keyed by `code` |
| STO-02 | `setAppState` | AppState object | `appState` updated |
| STO-03 | `setSelectedMode` | `"Waiting"` | `selectedMode === "Waiting"` |
| STO-04 | `setSelectedMode` | `null` | `selectedMode === null` |
| STO-05 | `setSearchQuery` | `"12"` | `searchQuery === "12"` |
| STO-06 | `setSearchQuery` | `null` | `searchQuery === ""` (defensive) |
| STO-07 | `bumpTick` | — | `tick` incremented by 1 |
| STO-08 | `applyBulkCategories` (add) | codes=[A,B], cat=vip, add=true | Both tables gain `vip`, snapshot returned |
| STO-09 | `applyBulkCategories` (remove) | codes=[A,B], cat=vip, add=false | Both tables lose `vip` |
| STO-10 | `restoreCategoriesSnapshot` | Previous snapshot | Categories reverted |

**Count: 10 tests**

---

#### `frontend/src/store/useSelectionStore.js` — `useSelectionStore.test.js`

| # | Action | Input | Expected |
|---|--------|-------|----------|
| SEL-01 | `toggle` | code=`R#001` (not selected) | `selectedCodes` includes `R#001` |
| SEL-02 | `toggle` | code=`R#001` (already selected) | `selectedCodes` excludes `R#001` |
| SEL-03 | `clear` | — | `selectedCodes = []` |
| SEL-04 | `isSelected` | code in list | `true` |
| SEL-05 | `isSelected` | code not in list | `false` |

**Count: 5 tests**

---

### 2.4 Frontend Unit Test Summary

| Test File | Count |
|-----------|-------|
| formatRoomId.test.js | 13 |
| time.test.js | 15 |
| fmtTime.test.js | 11 |
| categories.test.js | 8 |
| sections.test.js | 3 |
| responsive.test.js | 12 |
| filtering.test.js | 14 |
| useAppStore.test.js | 10 |
| useSelectionStore.test.js | 5 |
| **TOTAL** | **91** |

---

## 3. Playwright E2E Inventory

### 3.1 Previously Authored (Unexecuted) Specs

These were authored during Phases G and H but **never executed**:

| File | Phase | Scenarios | Status |
|------|-------|-----------|--------|
| `tests/e2e/phase_g_clock.spec.ts` | G | 1 (clock advance → "1 Min 0s" after 60s) | Authored, never run |
| `tests/e2e/phase_g_reload.spec.ts` | G | 1 (waiting timer persists across page reload) | Authored, never run |
| `tests/e2e/phase_g_two_tab.spec.ts` | G | 1 (two-tab sync within 12s) | Authored, never run |
| `tests/e2e/phase_h_filtering.spec.ts` | H | 9 (filtering scenarios from doc 06 §9) | Authored (some stubs), never run |

**Total existing E2E specs: 12 scenarios across 4 files**

---

### 3.2 New E2E Journeys (12 critical user journeys)

#### E2E-01: Startup & Initial Render

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Navigate to `/` | Page loads without errors |
| 2 | Wait for grid to hydrate | Loading spinner disappears |
| 3 | Count visible cards | 177 table cards rendered |
| 4 | Verify 5 sections with dotted dividers | Section boundaries visible |
| 5 | Verify all cards show "available" state | Grey backgrounds, `+` icons |
| 6 | Verify `Start Breakfast` button visible | Yellow button in AppBar |
| 7 | Verify `Reset` button NOT visible | — |
| 8 | Verify no NR section | No dynamic tables |

#### E2E-02: Pre-Breakfast Category Tagging

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Tap R#001 | Blue selection border appears |
| 2 | Tap R#003, R#005 | 3 cards selected, `CategoryMultiSelectPanel` visible with "3 selected" |
| 3 | Check VIP checkbox | All 3 cards get green background (`#C8E6C9`) + green border |
| 4 | Check Email checkbox | Cards show VIP priority (green stays dominant) |
| 5 | Uncheck VIP | Cards switch to Email orange background |
| 6 | Tap R#001 again | Deselected, panel shows "2 selected" |
| 7 | Click "Clear" link | All deselected, panel hidden |

#### E2E-03: Start Breakfast

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Click `Start Breakfast` | Button disappears, `Reset` button appears |
| 2 | Verify `CategoryMultiSelectPanel` hidden | Pre-breakfast panel gone |
| 3 | Verify mode tabs appear | "Not Arrived", "Waiting", "Seated" tabs visible |
| 4 | Verify category filter chips appear | VIP, Email, Complain chips visible |
| 5 | Verify `+ Add Extra Table` button visible | At bottom of grid |
| 6 | Tap R#001 (post-breakfast) | `TableDialog` opens (not selection toggle) |

#### E2E-04: Reserve Then Assign (Full Waiting Session Lifecycle)

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | (Breakfast started) Tap R#002 | TableDialog opens with "Reserve" + "Assign" buttons |
| 2 | Fill: adult=2, children=1, table_number="12", location=Indoor | Fields populated |
| 3 | Click `Reserve` | Dialog closes, R#002 becomes reserved card with "Waiting" bar |
| 4 | Verify waiting timer starts | Shows "0s" then ticks to "1s", "2s"... |
| 5 | Wait ~3 seconds | Timer shows ~3s |
| 6 | Tap R#002 (reserved card) | Dialog opens with pre-filled data (adult=2, children=1) |
| 7 | Click `Assign` | Card becomes occupied, "Clear" bar visible, elapsed min starts |
| 8 | Verify waiting_session was created | (Backend check via API) |

#### E2E-05: Close Requires Comment

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Reserve R#003 (adult=1) | Reserved card |
| 2 | Tap R#003, click `Close` with empty comment | Inline validation error, dialog stays open |
| 3 | Type "no show" in comment field | Error clears |
| 4 | Click `Close` | R#003 returns to available state |
| 5 | If R#003 was dynamic → verify it's removed | (Only for dynamic tables) |

#### E2E-06: Clear Occupied Table

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Assign R#004 directly (available → occupied) | Occupied card with "Clear" bar |
| 2 | Open dialog on R#004, click `Clear` button | R#004 returns to available |
| 3 | Verify NO waiting_session was written | (R-02 preserved — Clear does not write session) |

#### E2E-07: Reassign & Reserve-from-Occupied

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Assign R#005 (→ occupied) | Occupied card |
| 2 | Tap R#005, click `Reassign` with adult=3 | Card stays occupied, timer resets, `waiting_session` of type `occupied` written |
| 3 | Tap R#005, click `Reserve` (reserve-from-occupied) | Card becomes reserved, `waiting_session` of type `occupied` written, waiting timer starts |
| 4 | Verify two `waiting_sessions` total for R#005 | Backend API confirms |

#### E2E-08: Dynamic Table Add & Clear

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Click `+ Add Extra Table` | `AddDynamicTableDialog` opens |
| 2 | Leave name empty, click `Add` | Dynamic table `WC-1` created in NR section |
| 3 | Verify NR section header visible | "NR" label shown |
| 4 | Open dialog, type "Bar-1", click `Add` | `Bar-1` table appears |
| 5 | Assign `WC-1` (→ occupied), then clear | `WC-1` disappears (dynamic tables removed on return to available) |
| 6 | Verify `Bar-1` still exists | Only WC-1 was cleared |

#### E2E-09: Search & Filters (comprehensive)

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | Type "12" in search | 15 tables visible (R#012, R#112, R#120-129, R#212, R#312, R#412) |
| 2 | Clear search, click "Waiting" tab | Only reserved tables shown |
| 3 | Click VIP chip | Only reserved+VIP tables |
| 4 | Click "Seated" tab | Only occupied tables with VIP |
| 5 | Click active tab again (toggle off) | Returns to "All" mode |
| 6 | Verify category chips disappear on Reset | After reset, no chips |

#### E2E-10: Reset All

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | (Setup: reserve some, assign some, add dynamic) | Mixed state |
| 2 | Click `Reset` | Confirmation dialog appears |
| 3 | Verify dialog text: "All reservations and seated tables will be cleared. Dynamic tables will be removed." | Exact copy (CR-0020) |
| 4 | Click confirm | All tables → available, dynamic tables removed |
| 5 | Verify `Start Breakfast` button returns | Breakfast state reset |
| 6 | Verify `waiting_sessions` preserved | (Backend API: count unchanged) |
| 7 | Verify mode tabs hidden | Pre-breakfast state |

#### E2E-11: Reports — Current Date Tab

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | (Setup: create some waiting sessions via reserve+assign flow) | Sessions exist |
| 2 | Navigate to `/reports` | Report page loads |
| 3 | Verify "Current Date" tab active (default) | Underline tab style, orange text |
| 4 | Verify date range includes today | From/To fields populated |
| 5 | Verify summary cards: Rooms, Sessions, Avg, Max, Min | 5 cards with correct palette (C-27) |
| 6 | Verify room cards with expandable sessions | First room expanded by default |
| 7 | Click "Day Wise" tab | Tab switches, table with 6 columns renders |

#### E2E-12: Export XLSX/CSV/PDF

| Step | Action | Expected Outcome |
|------|--------|------------------|
| 1 | On Current Date tab, trigger XLSX download | File downloads with `.xlsx` extension |
| 2 | Verify download contains correct Content-Disposition header | Filename matches pattern |
| 3 | Trigger CSV download | `.csv` file downloads |
| 4 | Trigger PDF download | `.pdf` file downloads |
| 5 | Switch to Day Wise tab, trigger XLSX export | Day-wise XLSX downloads |

---

### 3.3 E2E Summary

| Category | File | Scenarios |
|----------|------|-----------|
| **Existing (unexecuted)** | phase_g_clock.spec.ts | 1 |
| | phase_g_reload.spec.ts | 1 |
| | phase_g_two_tab.spec.ts | 1 |
| | phase_h_filtering.spec.ts | 9 |
| **New journeys** | 01-startup.spec.ts | 1 |
| | 02-pre-breakfast-tagging.spec.ts | 1 |
| | 03-start-breakfast.spec.ts | 1 |
| | 04-reserve-then-assign.spec.ts | 1 |
| | 05-close-requires-comment.spec.ts | 1 |
| | 06-clear-occupied.spec.ts | 1 |
| | 07-reassign-reserve-from-occupied.spec.ts | 1 |
| | 08-dynamic-table-add-clear.spec.ts | 1 |
| | 09-search-and-filters.spec.ts | 1 |
| | 10-reset-all.spec.ts | 1 |
| | 11-reports-current-date.spec.ts | 1 |
| | 12-export-xlsx-csv-pdf.spec.ts | 1 |
| **TOTAL** | | **24 scenario files / ~40+ individual assertions** |

---

## 4. Coverage Traceability Matrix

### 4.1 By Phase/CR → Test Coverage

| Phase/CR | Requirement | Test Type | Test File(s) |
|----------|-------------|-----------|--------------|
| **Phase B** | `GET /api/healthz` returns 200 | Backend Integration | `test_health.py::HLT-01` |
| **Phase C** | 177 tables seeded | Backend Unit | `test_seed.py::test_seed_creates_177_tables` |
| | Section distribution correct | Backend Unit | `test_seed.py::test_seed_section_distribution` |
| | Seed idempotent | Backend Unit | `test_seed.py::test_seed_idempotent` |
| | Schema validators | Backend Unit | `test_seed.py::test_schema_validator_rejects_bad_status` |
| | Index uniqueness | Backend Unit | `test_seed.py::test_unique_code_constraint` |
| | Repository round-trips | Backend Unit | `test_repositories.py::*` (10 tests) |
| **Phase D** | 7 state-machine transitions (happy path) | Backend Integration | `test_state_machine.py::SM-01,04,05,07,11,14,17` |
| | 7 wrong-state rejections (409) | Backend Integration | `test_state_machine.py::SM-02,03,06,09,10,12,13,15,16,18,19` |
| | Waiting session written on Reserved→Occupied | Backend Integration | `test_state_machine.py::SM-05` |
| | Waiting session written on Occupied→Occupied (reassign) | Backend Integration | `test_state_machine.py::SM-14` |
| | Waiting session written on Occupied→Reserved | Backend Integration | `test_state_machine.py::SM-17` |
| | NO session on Clear (R-02) | Backend Integration | `test_state_machine.py::SM-11`, E2E `06-clear-occupied` |
| | Optimistic CC (version + If-Match) | Backend Integration | `test_state_machine.py::OCC-01,02,03` |
| | Concurrency (two parallel mutations) | Backend Integration | `test_concurrency.py::CONC-01,02,03` |
| | Provider architecture (C-01) | Backend Unit | `test_provider_architecture.py::ARCH-01,02,03` |
| **Phase D'** | Admin CRUD (create/update/delete) | Backend Integration | `test_admin_crud.py::CRUD-01..08` |
| | Bulk CSV/XLSX import | Backend Integration | `test_bulk_import.py::IMP-01..07` |
| | Admin excludes is_dynamic/categories (C-09) | Backend Integration | `test_admin_crud.py::CRUD-01` (asserts `is_dynamic=false, categories=[]`) |
| **Phase E** | 177 cards render on `/` | E2E | `01-startup.spec.ts` |
| | Responsive column counts | Frontend Unit | `responsive.test.js::RSP-01..12` |
| | Category colors (VIP/Email/Complain priority) | Frontend Unit | `categories.test.js::CAT-U-01..08` |
| | Card chrome colors never change (C-10) | E2E | `01-startup.spec.ts` (visual check) |
| | Section bucketing | Frontend Unit | `sections.test.js::SEC-01..03` |
| **Phase F** | Reserve + Assign full round-trip | E2E | `04-reserve-then-assign.spec.ts` |
| | Close requires comment (422) | Backend + E2E | `test_state_machine.py::SM-08`, `05-close-requires-comment.spec.ts` |
| | Pre-breakfast category tagging | E2E | `02-pre-breakfast-tagging.spec.ts` |
| | Start breakfast toggles UI | E2E | `03-start-breakfast.spec.ts` |
| | Dynamic table creation + deletion | E2E | `08-dynamic-table-add-clear.spec.ts` |
| | Reassign + Reserve-from-occupied | E2E | `07-reassign-reserve-from-occupied.spec.ts` |
| | Reset confirmation + behavior | E2E | `10-reset-all.spec.ts` |
| | Selection store (C-14) | Frontend Unit | `useSelectionStore.test.js::SEL-01..05` |
| | Optimistic CC frontend (C-02) | E2E | `04-reserve-then-assign.spec.ts` (409 handled) |
| **Phase G** | Timer ticks correctly (1s cadence) | E2E | `phase_g_clock.spec.ts` |
| | Timer persists across reload (C-15) | E2E | `phase_g_reload.spec.ts` |
| | Two-tab sync within 12s | E2E | `phase_g_two_tab.spec.ts` |
| | Tick store (`bumpTick`) | Frontend Unit | `useAppStore.test.js::STO-07` |
| | Datetime ISO with UTC offset (C-19) | Backend Unit | `test_datetime_contract.py::DT-01..04` |
| | No pre-formatted display strings (C-20) | Backend Unit | `test_datetime_contract.py::DT-03` |
| | CR-0013a floor-at-zero | Frontend Unit | `time.test.js::TM-04,TM-09` |
| **Phase H** | Search by code (`formatRoomId`) | Frontend Unit + E2E | `formatRoomId.test.js`, `filtering.test.js::FIL-02,03`, `phase_h_filtering.spec.ts` |
| | Mode tabs filter by status | Frontend Unit + E2E | `filtering.test.js::FIL-04,05`, `09-search-and-filters.spec.ts` |
| | Category chips OR logic | Frontend Unit + E2E | `filtering.test.js::FIL-05,14`, `09-search-and-filters.spec.ts` |
| | Sort: Waiting mode by `waiting_start_time` ASC (C-23) | Frontend Unit | `filtering.test.js::FIL-13` |
| | Sort: All mode by (statusPriority, extractNumber) (C-24) | Frontend Unit | `filtering.test.js::FIL-12` |
| | Filter visibility gates on breakfast (C-25) | E2E | `03-start-breakfast.spec.ts`, `phase_h_filtering.spec.ts` |
| | Search only matches `code` (C-21) | Frontend Unit | `filtering.test.js::FIL-02` |
| **Phase H+** | ModeTabs self-gate on breakfast_started (C-25) | Frontend Unit + E2E | `filtering.test.js::FIL-08,09` |
| | SearchField width variant pre-breakfast | E2E | `01-startup.spec.ts` (pre-breakfast layout check) |
| | `selectedMode` cleared on Reset + Start Breakfast | Frontend Unit | `filtering.test.js::FIL-06` |
| **Phase I** | Current-date report aggregation | Backend Integration | `test_reports.py::RPT-01..03` |
| | Day-wise report aggregation | Backend Integration | `test_reports.py::RPT-03` |
| | IST timezone boundaries (C-26) | Backend Integration | `test_reports.py::RPT-10` |
| | Report `type` filter (CR-0021) | Backend Integration | `test_reports.py::RPT-06,07,08,09` |
| | Legacy docs without `type` (CR-0021) | Backend Integration | `test_reports.py::RPT-11` |
| | Export: XLSX/CSV/PDF output | Backend Integration | `test_exports.py::EXP-01..07` |
| | Report page UI + tabs | E2E | `11-reports-current-date.spec.ts` |
| | Report exports download | E2E | `12-export-xlsx-csv-pdf.spec.ts` |
| | Report visual palette (C-27) | E2E | `11-reports-current-date.spec.ts` (colour check) |
| | Report cache invalidation (CR-0022) | E2E | `04-reserve-then-assign.spec.ts` (navigate to reports after mutation) |
| **CR-0019** | First-second timer stall fix | E2E | `phase_g_clock.spec.ts` (verified at +1179ms) |
| **CR-0020** | Reset dialog copy trimmed | E2E | `10-reset-all.spec.ts` step 3 |
| **CR-0024** | Toggle removed from report page | E2E | `11-reports-current-date.spec.ts` (assert no toggle) |
| **CR-0025** | Occupied dialog comment readOnly | E2E | `06-clear-occupied.spec.ts` (verify field state) |
| | Card-level Clear bar is passive (no click) | E2E | `06-clear-occupied.spec.ts` (click bar → nothing happens) |
| **CR-0026** | Mobile dialog gutter 16px | E2E | Viewport test at 375px |
| **CR-0027** | AddDynamicTableDialog mobile parity | E2E | `08-dynamic-table-add-clear.spec.ts` (375px viewport) |
| **CR-0028** | Mobile: selected-count + Clear hidden below `sm` | E2E | `02-pre-breakfast-tagging.spec.ts` (375px viewport) |

---

### 4.2 Constraint Coverage

| Constraint | Description | Test(s) |
|------------|-------------|---------|
| C-01 | TableService never imports Motor | `test_provider_architecture.py::ARCH-01` |
| C-02 | Frontend If-Match header | E2E (verify 409 on stale version) |
| C-03 | Only TableService mutates state-machine fields | `test_provider_architecture.py` (structural) |
| C-04 | Use `code` not `id` for labels | All E2E tests (use `data-testid="table-card-R#XXX"`) |
| C-05 | `ensure_utc()` for datetime comparisons | `test_datetime_contract.py` |
| C-06 | `waiting_sessions` survives Reset | `test_app_state.py::AS-06`, E2E `10-reset-all` step 6 |
| C-07 | `version` incremented on every mutation | `test_state_machine.py::OCC-01` (assert version+1) |
| C-08 | Dynamic creation route is `/api/tables/dynamic` | `test_dynamic_tables.py::DYN-01` |
| C-09 | Admin CRUD excludes is_dynamic/categories | `test_admin_crud.py::CRUD-01` |
| C-10 | Card chrome colors never change | E2E visual checks |
| C-11 | Selection border overrides category border | E2E `02-pre-breakfast-tagging` |
| C-12 | Categories bypass provider | `test_categories.py` (verifies direct repo path works) |
| C-13 | Mode tab + search are client-only | `useAppStore.test.js` (no API call) |
| C-14 | Selection store client-only, cleared on Start/Reset | `useSelectionStore.test.js`, E2E `03-start-breakfast`, `10-reset-all` |
| C-15 | Server is start-time authority | `phase_g_reload.spec.ts` |
| C-16 | 1s tick, no catch-up | `phase_g_clock.spec.ts` |
| C-17 | Cards subscribe to own slice + tick only | Frontend unit (render-count if feasible) |
| C-18 | Polling pauses during mutation | `phase_g_two_tab.spec.ts` |
| C-19 | All datetimes ISO-8601 with UTC offset | `test_datetime_contract.py::DT-01..04` |
| C-20 | Server emits ISO instants only | `test_datetime_contract.py::DT-03` |
| C-21 | Search matches `code` only | `filtering.test.js::FIL-02` |
| C-22 | selectedMode/searchQuery client-only | `useAppStore.test.js::STO-03..06` |
| C-23 | Waiting sort by `waiting_start_time` ASC | `filtering.test.js::FIL-13` |
| C-24 | All mode sort: (statusPriority, extractNumber) | `filtering.test.js::FIL-12` |
| C-25 | Filter visibility gates on breakfast_started | `filtering.test.js::FIL-08,09,14`, E2E `03-start-breakfast` |
| C-26 | IST midnight boundaries on reports | `test_reports.py::RPT-10` |
| C-27 | Report visual palette lock | E2E `11-reports-current-date` (colour assertions) |

---

## 5. CI Requirements

### 5.1 Test Runner Configuration

| Layer | Tool | Config File | Command |
|-------|------|-------------|---------|
| Backend | pytest + pytest-asyncio | `backend/pytest.ini` | `cd backend && python -m pytest tests/ -v --tb=short` |
| Frontend Unit | Vitest | `frontend/vitest.config.js` (NEW) | `cd frontend && npx vitest run --reporter=verbose` |
| E2E | Playwright | `playwright.config.ts` (NEW) | `npx playwright test --reporter=list` |
| Lint (Python) | ruff | `backend/ruff.toml` | `cd backend && ruff check .` |
| Lint (JS) | ESLint | existing config | `cd frontend && npx eslint src/ --ext .js,.jsx` |

### 5.2 CI Matrix

```yaml
matrix:
  backend:
    python: ["3.11"]
    mongo: ["6.0", "7.0"]
  frontend:
    node: ["20"]
    browsers: ["chromium", "webkit"]
```

### 5.3 CI Pipeline Stages

```
1. Lint (parallel)
   ├── ruff check backend/
   └── eslint frontend/src/

2. Backend Tests
   └── pytest backend/tests/ -v (against test DB)

3. Frontend Unit Tests
   └── vitest run

4. E2E Tests (requires running backend + frontend)
   ├── Playwright chromium
   └── Playwright webkit

5. Coverage Report
   ├── pytest --cov=backend/services --cov=backend/routers
   └── vitest run --coverage
```

### 5.4 CI Checklist Document (`/app/docs/CI.md`)

Must contain:
- Test runner versions and configs
- Environment variable requirements (MONGO_URL, DB_NAME, REACT_APP_BACKEND_URL, E2E_BASE_URL)
- How to run each test suite locally
- How to interpret failures
- Coverage thresholds and how to check them

---

## 6. Exit Criteria

### 6.1 Quantitative Gates

| Gate | Target | Measurement |
|------|--------|-------------|
| Backend pytest | 100% pass (0 failures) | `pytest` exit code 0 |
| Frontend Vitest | 100% pass (0 failures) | `vitest run` exit code 0 |
| Playwright E2E | 100% pass (0 failures) on chromium | Playwright report |
| Backend service coverage | ≥ 85% | `pytest --cov=services` |
| Backend router coverage | ≥ 70% | `pytest --cov=routers` |
| Frontend store coverage | ≥ 90% | `vitest --coverage` on `store/` |
| Frontend hooks coverage | ≥ 80% | `vitest --coverage` on `hooks/` |
| Frontend components coverage | ≥ 50% | Primarily via Playwright |
| Lint (ruff) | 0 errors | `ruff check` exit code 0 |
| Lint (ESLint) | 0 errors | `eslint` exit code 0 |

### 6.2 Qualitative Gates

| Gate | Criteria |
|------|----------|
| State machine parity | All 7 transitions + 12 wrong-state rejections pass |
| Datetime contract | All API responses carry UTC offset (C-19, C-20) |
| Concurrency | Two parallel mutations → exactly 1 wins |
| Report accuracy | Aggregates match hand-calculated reference |
| IST timezone | Cross-midnight events appear in correct IST date |
| Export integrity | XLSX opens in LibreOffice; CSV in Excel; PDF renders A4 |
| Timer persistence | Reload does not reset timer (C-15) |
| Two-tab sync | Mutation in tab A visible in tab B within 12s |
| Reset preserves sessions | `waiting_sessions` count unchanged after reset (C-06) |

### 6.3 UAT Manual Checklist (14 items from doc 19 §8)

- [ ] Tag VIP on 5 random tables; restart app; tags still present
- [ ] Start breakfast; tabs appear; filter chips appear
- [ ] Reserve a table; check the seconds tick
- [ ] Wait ~30s; assign the reserved table; report shows the waiting time
- [ ] Reassign an occupied table; report shows the previous occupied time
- [ ] Add a dynamic table "WC-1"; clear it; it disappears
- [ ] Add a dynamic table with custom name "Bar-1"; reset; it disappears
- [ ] Type `12` in search → R#012, R#112, R#120-129, R#212, R#312, R#412 visible
- [ ] Toggle VIP filter → only VIP tables visible (per OR semantics)
- [ ] Open reports → today's range shows the test session
- [ ] Export XLSX → file downloads; orange Room cells, indented sessions
- [ ] Export CSV → opens cleanly in Excel
- [ ] Export PDF → A4 layout, summary band, per-room table
- [ ] Reset all → all tables become available; waiting_sessions preserved

### 6.4 Sign-Off Criteria

| Criterion | Required |
|-----------|----------|
| All automated tests green | YES |
| < 1 critical bug open | YES |
| UAT manual checklist completed | YES |
| Coverage targets met | YES |
| CI.md document authored | YES |
| Owner sign-off | YES (verbatim approval per Q6 governance) |

---

## Grand Total

| Layer | Test Count |
|-------|-----------|
| Backend (existing) | 18 |
| Backend (new) | 93 |
| Frontend Unit (new) | 91 |
| E2E Playwright (existing, unexecuted) | 12 scenarios |
| E2E Playwright (new) | 12 journeys |
| **TOTAL** | **~226 automated tests** |
