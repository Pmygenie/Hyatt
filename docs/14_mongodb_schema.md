# 14 — MongoDB Schema Design

> Read §04 first for the entity overview. This document defines the **exact
> Mongo schemas, indexes, and migration mapping** the codebase will use.

## 1. Database & collections

- **Database name**: from env `DB_NAME` (do not hardcode).
- **Collections**: `tables`, `waiting_sessions`, `app_state`.
- **Encoding**: All datetime fields stored as BSON `Date` in **UTC**.
- **All `_id`s** that are not the singleton `"global"` are `ObjectId`. The
  service layer exposes them as strings (see PyObjectId in §13).

## 2. Collection: `tables`

### 2.1 Schema (JSON-Schema validator, optional)

```js
db.createCollection("tables", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["code", "status", "is_dynamic", "version", "categories",
                 "created_at", "updated_at"],
      properties: {
        code:               { bsonType: "string", pattern: "^[A-Za-z#0-9\\-_ .]+$" },
        is_dynamic:         { bsonType: "bool" },
        section:            { bsonType: ["int", "null"], minimum: 0, maximum: 4 },
        sort_order:         { bsonType: ["int", "null"], minimum: 0 },
        status:             { enum: ["available", "reserved", "occupied"] },
        version:            { bsonType: "int", minimum: 0 },
        guests:             { bsonType: ["int", "null"], minimum: 0 },
        adult:              { bsonType: ["int", "null"], minimum: 0 },
        children:           { bsonType: ["int", "null"], minimum: 0 },
        items:              { bsonType: ["int", "null"], minimum: 0 },
        table_number:       { bsonType: ["string", "null"], maxLength: 64 },
        location_type:      { enum: ["indoor", "outdoor", null] },
        comments:           { bsonType: ["string", "null"], maxLength: 1024 },
        bill_amount:        { bsonType: ["string", "null"], maxLength: 32 },
        reservation_time:   { bsonType: ["string", "null"], maxLength: 16 },
        waiting_start_time: { bsonType: ["date", "null"] },
        occupied_time:      { bsonType: ["date", "null"] },
        categories: {
          bsonType: "array",
          items: { enum: ["vip", "email", "complain"] },
          uniqueItems: true,
        },
        created_at:         { bsonType: "date" },
        updated_at:         { bsonType: "date" },
      },
    },
  },
  validationLevel: "moderate",
});
```

> The validator is **moderate** so partial-doc upserts during migration don't
> fail. It can be tightened to `strict` after Phase E lands.

### 2.2 Indexes

```js
db.tables.createIndex({ code: 1 }, { unique: true });
db.tables.createIndex({ status: 1, sort_order: 1 });
db.tables.createIndex({ is_dynamic: 1 });
db.tables.createIndex({ categories: 1 });          // multikey
// Optional: case-insensitive collation index for search if we move search server-side
db.tables.createIndex({ code: 1 }, { collation: { locale: "en", strength: 2 }, name: "code_ci" });
```

### 2.3 Example document

```json
{
  "_id": ObjectId("66ed4a0d..."),
  "code": "R#012",
  "is_dynamic": false,
  "section": 0,
  "sort_order": 12,
  "status": "reserved",
  "version": 4,
  "guests": 4,
  "adult": 2,
  "children": 2,
  "items": null,
  "table_number": "12",
  "location_type": "indoor",
  "comments": null,
  "bill_amount": null,
  "reservation_time": "9:42 AM",
  "waiting_start_time": ISODate("2024-09-04T04:12:00Z"),
  "occupied_time": null,
  "categories": ["vip"],
  "created_at": ISODate("2024-08-01T00:00:00Z"),
  "updated_at": ISODate("2024-09-04T04:12:00Z")
}
```

## 3. Collection: `waiting_sessions`

### 3.1 Schema

```js
db.createCollection("waiting_sessions", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["table_code", "seconds", "timestamp", "type", "created_at"],
      properties: {
        table_code:    { bsonType: "string" },
        seconds:       { bsonType: "int", minimum: 1 },
        timestamp:     { bsonType: "date" },
        type:          { enum: ["waiting", "occupied"] },
        adult:         { bsonType: ["int", "null"] },
        children:      { bsonType: ["int", "null"] },
        location_type: { enum: ["indoor", "outdoor", null] },
        comments:      { bsonType: ["string", "null"] },
        created_at:    { bsonType: "date" },
      },
    },
  },
  validationLevel: "moderate",
});
```

### 3.2 Indexes

```js
db.waiting_sessions.createIndex({ table_code: 1, timestamp: 1 });
db.waiting_sessions.createIndex({ timestamp: 1 });
// Optional: TTL index for retention (NOT enabled v1)
// db.waiting_sessions.createIndex({ created_at: 1 }, { expireAfterSeconds: 60*60*24*400 });
```

### 3.3 Example document

```json
{
  "_id": ObjectId("66ed4b21..."),
  "table_code": "R#012",
  "seconds": 312,
  "timestamp": ISODate("2024-09-04T04:17:12Z"),
  "type": "waiting",
  "adult": 2,
  "children": 2,
  "location_type": "indoor",
  "comments": null,
  "created_at": ISODate("2024-09-04T04:17:12Z")
}
```

## 4. Collection: `app_state` (singleton)

### 4.1 Schema

```js
db.createCollection("app_state", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["_id", "breakfast_started", "selected_tables",
                 "active_category_filters", "updated_at"],
      properties: {
        _id:                     { bsonType: "string" },     // always "global"
        breakfast_started:       { bsonType: "bool" },
        selected_tables:         { bsonType: "array", items: { bsonType: "string" } },
        active_category_filters: { bsonType: "array",
                                   items: { enum: ["vip", "email", "complain"] } },
        updated_at:              { bsonType: "date" },
      },
    },
  },
});
```

### 4.2 Example

```json
{
  "_id": "global",
  "breakfast_started": true,
  "selected_tables": [],
  "active_category_filters": ["vip"],
  "updated_at": ISODate("2024-09-04T04:10:00Z")
}
```

## 5. Seed data

177 regular tables. Pulled verbatim from `main.dart:107-294`:

```python
REGULAR_TABLE_CODES = (
    [f"R#{i:03d}" for i in range(1, 26)]            # 25
  + [f"R#{i:03d}" for i in range(104, 139)]         # 35
  + [f"R#{i:03d}" for i in range(203, 242)]         # 39
  + [f"R#{i:03d}" for i in range(301, 342)]         # 41
  + [f"R#{i:03d}" for i in range(403, 440)]         # 37
)
# Total: 177
```

Section mapping function:

```python
def section_for(code: str) -> Optional[int]:
    n = int(re.sub(r"[^0-9]", "", code) or 0)
    if   1   <= n <= 25:  return 0
    elif 104 <= n <= 138: return 1
    elif 203 <= n <= 241: return 2
    elif 301 <= n <= 341: return 3
    elif 403 <= n <= 439: return 4
    return None  # dynamic tables
```

## 6. Migration mapping (from SharedPreferences)

Already detailed in §07. Reproduced compactly here:

| SharedPreferences key | Mongo target | Transform |
|----------------------|--------------|-----------|
| `tables_state[i]` JSON | `tables` doc | `status: int → string`; `id → code`; ISO → BSON date |
| `breakfast_started` (bool) | `app_state.breakfast_started` | direct |
| `selected_tables` (list) | `app_state.selected_tables` | direct |
| `active_category_filters` (list) | `app_state.active_category_filters` | direct |
| `table_categories` (JSON) | `tables[*].categories` (embedded) | `{code: [cat...]}` → `$set: {categories: [...]}` per doc |
| `waiting_time_<code>` items `"<sec>\|<ISO>"` | `waiting_sessions` | `type: "waiting"`, split on `\|` |
| `waitingtime_<code>` items `"<sec>:<ISO>"` | `waiting_sessions` | `type: "occupied"`, split on `:` |

## 7. Why the schema is shaped this way

1. **`code` (not `id`) for the human-facing label** so it doesn't collide
   with Mongo's `_id`.
2. **`version` field** for optimistic CC across two devices.
3. **Embedded `categories`** because it's a 1-3 entry array per table —
   keeping it joined would add a query per row.
4. **Singleton `app_state`** with `_id: "global"` so a single document
   round-trip restores the equivalent of `_loadBreakfastState()`.
5. **`type` discriminator on `waiting_sessions`** because the Flutter app
   already has *two* sources of session data — we unify them at the schema
   level, not in code.
6. **No `users` collection** because the user has explicitly deferred auth
   (§17). The schema is designed so adding `tenant_id` later is additive.

## 8. Dual-mode fields (API/POS mode — future)

When Mode B (API/POS two-way WebSocket sync) is implemented, the `tables`
collection will gain additional fields. These are **not added in Phase D** —
documented here for schema planning.

```js
// Additional fields on tables documents (API mode only)
{
  "pos_id": "ext-table-7B",            // External POS table identifier
  "last_pos_sync": ISODate("..."),      // Last successful sync timestamp
  "sync_status": "synced",             // "synced" | "pending" | "conflict" | "offline"
  "pending_outbound": { ... }           // Queued action to push to POS (null when synced)
}
```

The `app_state` singleton will also gain:

```js
{
  "table_source": "local",              // "local" | "api" — runtime config flag
  "pos_ws_url": null,                   // POS WebSocket URL (null in local mode)
  "pos_connected": false                // Live connection status
}
```

Full architecture: `/app/docs/21_dual_mode_architecture.md`

## 9. Operational notes

- **Backups**: `mongodump --uri="$MONGO_URL"` daily; `waiting_sessions` is
  append-only so incremental backups are simple.
- **Restore drill**: tested with a copy of the seed + a few hundred
  sessions; full restore < 1s on free tier.
- **Index size**: < 1MB total; no concerns.
- **Sharding**: not needed at v1's scale (`< 100MB`).
