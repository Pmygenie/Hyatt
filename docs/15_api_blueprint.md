# 15 — REST API Blueprint

> Versioned implicitly — all paths prefixed with `/api` (per platform
> ingress rules). Every endpoint is JSON in / JSON out. UTF-8.
> Timestamps are ISO 8601 with `Z` suffix.

## 1. Headers

| Header | Used by |
|--------|---------|
| `Content-Type: application/json` | All non-export endpoints |
| `If-Match: <version>` | Optional optimistic CC on mutators |
| `Idempotency-Key: <uuid>` | Optional client-supplied; service may dedup |

## 2. Schemas (TypeScript shorthand)

```ts
type TableStatus = 'available' | 'reserved' | 'occupied';
type LocationType = 'indoor' | 'outdoor';
type Category = 'vip' | 'email' | 'complain';

type Table = {
  id: string;                  // PyObjectId as string
  code: string;                // e.g. "R#012", "WC-1"
  is_dynamic: boolean;
  section: number | null;      // 0..4
  sort_order: number | null;
  status: TableStatus;
  version: number;
  guests: number | null;
  adult: number | null;
  children: number | null;
  items: number | null;
  table_number: string | null;
  location_type: LocationType | null;
  comments: string | null;
  bill_amount: string | null;
  reservation_time: string | null;     // "9:42 AM"
  waiting_start_time: string | null;   // ISO
  occupied_time: string | null;        // ISO
  categories: Category[];
  created_at: string;
  updated_at: string;
};

type AppState = {
  breakfast_started: boolean;
  selected_tables: string[];               // codes
  active_category_filters: Category[];
  updated_at: string;
};

type ReservePayload = {
  adult?: number | null;
  children?: number | null;
  table_number?: string | null;
  location_type?: LocationType | null;
};

type AssignPayload = ReservePayload & {
  comments?: string | null;
};

type ClosePayload = {
  comments: string;     // REQUIRED non-empty (validated)
};
```

## 3. Endpoints

### 3.1 Health

```
GET /api/healthz                       → 200 { "status": "ok" }
```

### 3.2 App state

```
GET    /api/app/state                  → 200 AppState
PATCH  /api/app/state                  body: { selected_tables?, active_category_filters? }
                                        → 200 AppState
POST   /api/app/start-breakfast        → 200 AppState   (sets breakfast_started=true; clears selected_tables)
POST   /api/app/reset                  → 200 { app_state: AppState, reset_count: number }
                                        - tables: all → available, dynamics removed
                                        - waiting_sessions: PRESERVED
                                        - app_state: breakfast_started=false; selected_tables=[]; filters=[]
```

### 3.3 Tables — query

```
GET /api/tables                                          → 200 Table[]
GET /api/tables?status=available                         → 200 Table[]
GET /api/tables?status=reserved&category=vip             → 200 Table[]
GET /api/tables?is_dynamic=true                          → 200 Table[]
GET /api/tables?code_contains=12                         → 200 Table[]
   # Search is performed server-side using $regex on the formatted code,
   # case-insensitive, escaped input (see Risk R-12 mitigation).
GET /api/tables/{code}                                   → 200 Table | 404
```

### 3.4 Tables — mutators

All mutators return the updated `Table` with the incremented `version`.

```
POST /api/tables/{code}/reserve
  body: ReservePayload                              → 200 Table
                                                    → 409 if status != available
POST /api/tables/{code}/assign
  body: AssignPayload                               → 200 Table
                                                    → 409 if status not in (available, reserved)
                                                    → side-effect: if was reserved, inserts a
                                                      waiting_session of type "waiting"
POST /api/tables/{code}/close
  body: ClosePayload (comments required)            → 200 Table
                                                    → 422 if comments empty
                                                    → 409 if status != reserved
                                                    → side-effect: if dynamic, deletes the table
POST /api/tables/{code}/clear
  body: {}                                          → 200 Table
                                                    → 409 if status != occupied
                                                    → side-effect: if dynamic, deletes the table
                                                    → side-effect: DOES NOT write a waiting session
                                                      (Flutter parity; bug R-02 preserved)
POST /api/tables/{code}/reassign
  body: AssignPayload                               → 200 Table
                                                    → 409 if status != occupied
                                                    → side-effect: inserts waiting_session of type "occupied"
                                                                   for the previous occupied duration
POST /api/tables/{code}/reserve-from-occupied
  body: ReservePayload                              → 200 Table
                                                    → 409 if status != occupied
                                                    → side-effect: inserts waiting_session of type "occupied"
                                                                   for the previous occupied duration
```

### 3.5 Dynamic tables

```
POST /api/tables
  body: { name?: string | null }                    → 201 Table
   # If name is missing/empty/whitespace → server computes "WC-<N+1>" where
   #   N = count of tables with code starting with "WC".
   # Returns 409 if a table with the resolved code already exists.
```

### 3.6 Categories (bulk)

```
POST /api/tables/categories/bulk
  body: { codes: string[], category: Category, add: boolean }
   # add=true  → $addToSet
   # add=false → $pull
                                                    → 200 { matched: number, modified: number }
```

### 3.7 Reports

```
GET /api/reports/current-date?from=YYYY-MM-DD&to=YYYY-MM-DD
                                                    → 200 {
                                                        rows: Array<{
                                                          table_code: string,
                                                          sessions: Array<{ seconds, timestamp, type }>,
                                                          n: number,
                                                          avg: number,
                                                          max: number,
                                                          min: number,
                                                        }>,
                                                        summary: { avg: number, max: number, min: number }
                                                      }
                                                    → 400 if from > to

GET /api/reports/day-wise?from=YYYY-MM-DD&to=YYYY-MM-DD
                                                    → 200 {
                                                        days: Array<{
                                                          date: "YYYY-MM-DD",
                                                          total_rooms: number,
                                                          total_sessions: number,
                                                          avg: number,
                                                          max: number,
                                                          min: number,
                                                        }>
                                                      }

GET /api/reports/current-date/export?from=...&to=...&format=xlsx|csv|pdf
                                                    → 200 binary stream
                                                       Content-Disposition: attachment;
                                                         filename="Report_CurrentDate_<from>.<ext>"

GET /api/reports/day-wise/export?from=...&to=...&format=xlsx|csv|pdf
                                                    → 200 binary stream
```

### 3.8 Tables — CRUD (Phase D')

Full CRUD for **permanent** table management. Used by the manager-only
`/admin/tables` page. Creates only permanent tables (`is_dynamic=false`,
`categories=[]`). Dynamic tables are created exclusively via the hostess
operational flow (§3.5). Categories are assigned exclusively via the
pre-breakfast tagging flow (§3.6).

```
POST /api/tables
  body: {
    code: string,                    // REQUIRED, unique
    section?: number | null,         // 0..4
    sort_order?: number | null,
  }
   # Always creates: is_dynamic=false, categories=[], status=available, version=0
   # is_dynamic and categories are NOT accepted in admin creation payload
                                     -> 201 Table
                                     -> 409 if code already exists

GET /api/tables/{code}               -> 200 Table | 404

PUT /api/tables/{code}
  body: {
    section?: number | null,
    sort_order?: number | null,
  }
   # Only metadata fields are updatable. status, version, is_dynamic,
   # categories, guest fields, and timing fields cannot be changed via PUT.
                                     -> 200 Table
                                     -> 404 if not found

DELETE /api/tables/{code}            -> 204 No Content
                                     -> 404 if not found
                                     -> 409 if status != "available" AND ?force != true
   # Query param: ?force=true to delete regardless of status
```

### 3.9 Tables — Bulk Import (Phase D')

```
POST /api/tables/bulk-import
  Content-Type: multipart/form-data
  body: file (CSV or XLSX)
   # Required columns: code
   # Optional columns: section, sort_order
   # NOT accepted: is_dynamic (always false), categories (always [])
   #
   # Rationale: Bulk import is an administrative/setup tool for permanent
   # tables. is_dynamic is an operational concept (hostess creates temporary
   # tables during service). categories are per-session data (hostess assigns
   # before each breakfast, cleared on reset). Neither belongs in a floor-plan
   # import.
   #
   # Behaviour: upsert by code
   #   - New code: insert as permanent table (is_dynamic=false, status=available)
   #   - Existing code: update section + sort_order ONLY
   #     (status, version, categories, guest fields, timing — NEVER overwritten)
                                     -> 200 {
                                        imported: number,
                                        updated: number,
                                        skipped: number,
                                        errors: Array<{
                                          row: number,
                                          code: string | null,
                                          error: string
                                        }>
                                     }
                                     -> 422 if file format unsupported
                                     -> 422 if required columns missing
```

### 3.10 (Optional) Import legacy SharedPreferences dump

```
POST /api/import/shared-preferences
  body: { raw: string }    // JSON or XML serialisation of the SharedPreferences contents
                                                    → 200 {
                                                        imported_sessions: number,
                                                        imported_tables: number,
                                                        warnings: string[]
                                                      }
```

## 4. Error model

```json
{ "error": "<machine_code>", "detail": "<human message>", "current"?: Table }
```

| `error` | HTTP | When |
|--------|------|------|
| `validation_error` | 422 | Pydantic validation failure (FastAPI default body too) |
| `not_found` | 404 | `GET /tables/{code}` |
| `stale_or_invalid_state` | 409 | Mutator hit a wrong state |
| `code_conflict` | 409 | Adding a dynamic table whose code already exists |
| `bad_request` | 400 | `from > to`, etc. |
| `internal` | 500 | Unhandled (logged) |

## 5. Pagination

Not required for v1 (177 tables is tiny). When/if `waiting_sessions`
grows large, the per-table report can paginate with
`?session_offset=N&session_limit=M`. Not in v1.

## 6. Rate limiting / abuse

Not needed for v1 (single-tenant, internal). When auth is added (§17 option
B), per-user 60 RPS suffices.

## 7. Versioning

The API surface itself isn't versioned in the URL. Backwards-incompatible
changes will be tracked in `/app/docs/CHANGELOG.md`. We try hard to keep
PATCHes additive.

## 8. cURL examples

```sh
API=$(grep REACT_APP_BACKEND_URL /app/frontend/.env | cut -d= -f2)

# List all tables
curl -s "$API/api/tables" | jq

# Reserve R#012
curl -s -X POST "$API/api/tables/R%23012/reserve" \
  -H "Content-Type: application/json" \
  -d '{"adult":2,"children":2,"location_type":"indoor","table_number":"12"}' | jq

# Assign R#012 (writes waiting_session because it was reserved)
curl -s -X POST "$API/api/tables/R%23012/assign" \
  -H "Content-Type: application/json" -d '{}' | jq

# Try to Close without comment → 422
curl -i -X POST "$API/api/tables/R%23015/close" \
  -H "Content-Type: application/json" -d '{"comments":""}'
```

## 9. OpenAPI

FastAPI auto-generates `/api/openapi.json` and Swagger UI at `/api/docs`
(disabled in production via `docs_url=None` if desired). The OpenAPI schema
will be the single executable contract for the React client (we'll codegen
TS types from it in Phase C).

## 10. Test matrix

Each row in §3 has a corresponding test in `backend/tests/`:

- 2 unit tests per mutator: **happy path** + **wrong-state 409**.
- 1 integration test per workflow (full state-machine round-trip).
- 1 concurrency test: two concurrent assigns on the same reserved table —
  exactly one succeeds; the other gets 409.
- Report tests fed from a fixture of 50 sessions.
