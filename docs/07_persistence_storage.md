# 07 — Persistence & Storage

## 1. The Flutter storage layer

Everything is `SharedPreferences` (`com.example.hyatt` namespace on Android,
`NSUserDefaults` plist on iOS). All writes are asynchronous, all reads are
synchronous after a single `await SharedPreferences.getInstance()` warmup.

### 1.1 Complete key inventory

| Key | Type | Owner | Write triggers | Read triggers |
|----|------|-------|----------------|---------------|
| `tables_state` | `List<String>` (each = JSON-encoded table) | `_RestaurantHomePageState` | Any state mutation | `initState → _loadTableState` |
| `breakfast_started` | `bool` | same | `_saveBreakfastState()` | `initState → _loadBreakfastState` |
| `selected_tables` | `List<String>` (table ids) | same | same | same |
| `active_category_filters` | `List<String>` (`vip`/`email`/`complain`) | same | same | same |
| `table_categories` | `String` (JSON object) | same | same | same |
| `waiting_time_<tableId>` | `List<String>` (`"<seconds>\|<ISO>"`) | `_saveWaitingTime` | Reserved → Occupied transition | `report_screen._loadWaitingTimes` |
| `waitingtime_<tableId>` | `List<String>` (`"<seconds>:<ISO>"`) ⚠ different separator! | `_TableDialogState.saveWaitingTime` | Occupied → Reserved or Occupied → Occupied (reassign) | **NOT READ by report screen** — bug R-01 |

### 1.2 JSON shape stored in `tables_state`

Each entry of the list is a JSON string of:

```json
{
  "id": "R#012",
  "status": 2,                       // enum INDEX: 0=available,1=occupied,2=reserved
  "guests": 4,
  "items": 0,
  "elapsedTime": "12 Min",          // human string
  "billAmount": "₹0",
  "reservationTime": "9:42 AM",
  "occupiedTime": null,
  "tableNumber": "12",
  "waitingStartTime": "2024-09-04T09:42:00.000Z",
  "waitingTime": "5 Min 12s",
  "adult": 2,
  "children": 2,
  "locationType": "indoor",
  "comments": null,
  "isDynamic": false
}
```

### 1.3 JSON shape stored in `table_categories`

```json
{
  "R#012": ["vip", "email"],
  "R#117": ["complain"]
}
```

### 1.4 Waiting-session entry formats (two different ones!)

```
key="waiting_time_R#012",  values=["55|2024-09-04T10:30:00.000Z", "120|2024-09-04T11:15:00.000Z"]
key="waitingtime_R#012",   values=["180:2024-09-04T11:35:00.000Z"]            ← bug
```

Both formats embed a duration (seconds) and a timestamp (ISO 8601). The
report screen's parser handles `"|"` but **NOT** `":"`. The report therefore
**under-counts** occupied-duration sessions. This is bug R-01.

## 2. Migration strategy: SharedPreferences → MongoDB

### 2.1 One-time seed script (Phase D)

A Python script (`backend/scripts/seed_v1.py`) does:

```python
async def seed():
    db = motor_client[os.environ["DB_NAME"]]

    # 1) Drop legacy collections (only if --reset)
    # 2) Seed 177 regular tables from the constant list
    for code in REGULAR_TABLE_CODES:           # 177 items, exact from main.dart
        await db.tables.update_one(
            {"code": code},
            {"$setOnInsert": {
                "code": code,
                "is_dynamic": False,
                "section": section_for(code),
                "sort_order": int(code[2:]),
                "status": "available",
                "version": 0,
                "categories": [],
                "created_at": now_utc(),
                "updated_at": now_utc(),
            }},
            upsert=True,
        )

    # 3) Seed the singleton app_state
    await db.app_state.update_one(
        {"_id": "global"},
        {"$setOnInsert": {
            "_id": "global",
            "breakfast_started": False,
            "selected_tables": [],
            "active_category_filters": [],
            "updated_at": now_utc(),
        }},
        upsert=True,
    )

    # 4) Create indexes
    await db.tables.create_index("code", unique=True)
    await db.tables.create_index([("status", 1), ("sort_order", 1)])
    await db.tables.create_index("is_dynamic")
    await db.tables.create_index("categories")
    await db.waiting_sessions.create_index([("table_code", 1), ("timestamp", 1)])
    await db.waiting_sessions.create_index("timestamp")
```

This must be **idempotent** (`upsert=True`, `$setOnInsert`) so re-running it
on a populated DB does not clobber live state.

### 2.2 Optional: data import from a SharedPreferences dump

If a customer wants to bring history from an existing device, we provide an
**uploader endpoint**:

```
POST /api/import/shared-preferences
Content-Type: application/json
Body: { "raw": "<the full JSON or XML export of SharedPreferences>" }
```

The endpoint:

1. Parses both `waiting_time_*` and `waitingtime_*` keys.
2. Splits values on `"|"` OR `":"` (try both).
3. Inserts into `waiting_sessions` with `type` = `"waiting"` or `"occupied"`
   based on the key prefix.
4. Skips entries that don't parse cleanly (logs to a warning collection).
5. Optionally restores `tables_state` if the user wants in-flight tables.

This is **Phase J** (optional), not Phase D.

## 3. New persistence model

### 3.1 Authoritative read path

```
React component
  └─► useQuery(['tables'])
        └─► api.listTables() ──► GET /api/tables
                                   └─► Motor: db.tables.find().to_list()
                                               return [Table.from_mongo(d) for d in docs]
```

### 3.2 Authoritative write path

```
React click "Reserve"
  └─► useMutation(api.reserve)
        ├─► (optimistic) update Zustand store
        └─► POST /api/tables/{code}/reserve  body={adult, children, table_number, location_type}
              └─► TablesService.reserve(code, body)
                     │
                     ├─► (1) Load table doc; assert status == "available"
                     ├─► (2) Build the next state from §03 field table
                     ├─► (3) db.tables.update_one(
                     │           {"code": code, "version": v},          ← optimistic CC
                     │           {"$set": new_state, "$inc": {"version": 1}}
                     │       )
                     ├─► (4) If matched_count == 0: 409 Conflict
                     └─► (5) Return Table.from_mongo(updated_doc)
```

For transitions that need to write a waiting session **and** update the table,
the service uses a **session/transaction** so a partial failure doesn't leave
the system inconsistent:

```python
async with await client.start_session() as s:
    async with s.start_transaction():
        await db.waiting_sessions.insert_one(session_doc, session=s)
        await db.tables.update_one({...}, {...}, session=s)
```

(If the deployment Mongo isn't a replica set, we fall back to **insert
session first** then update table — the insert is the costly leftover; the
table doc can be reconciled from the session log if needed.)

### 3.3 Restore behaviour parity

The Flutter app calls **two** loads on startup:
- `_loadTableState()`
- `_loadBreakfastState()`

The React app makes **two** queries on mount:
- `useQuery(['tables'])` → fills the store's `tables` map
- `useQuery(['app_state'])` → fills `breakfastStarted`, `selectedTables`,
  `activeCategoryFilters`

To match Flutter's behaviour of "search and mode tab are forgotten on
restart", we **do not** store these in `app_state`; they live only in
client-side React state.

## 4. Data-loss matrix

A complete map of what is lost/preserved across each operation:

| Operation | Tables | App state (categories, filters, breakfast) | Waiting sessions |
|----------|--------|--------------------------------------------|------------------|
| App restart | preserved | preserved | preserved |
| Reset all tables | reset to defaults | wiped (breakfast=false, categories={}, filters={}) | **preserved** |
| Close a reserved table | becomes available (comment lost) | unchanged | not written |
| Clear an occupied table (inline) | becomes available | unchanged | **not written** (R-02) |
| Reassign an occupied table | stays occupied; timer reset | unchanged | **written** to `waitingtime_*` (R-01 path) |
| Reserve from occupied | becomes reserved | unchanged | **written** to `waitingtime_*` (R-01 path) |
| Add dynamic table | added (and persisted) | unchanged | n/a |
| Dynamic table cleared/closed → available | removed from list | unchanged | n/a (or written if path was reassign-like) |

The above will be **explicitly preserved** in the migration. Bug R-01 is
the only deliberate **fix** (we'll write both types of session into the
unified `waiting_sessions` collection so reports stop under-counting).

## 5. Storage requirements (capacity planning)

- 200 tables × ~600 bytes/doc = **~120KB** in `tables`.
- Worst case 1000 sessions/day × 365 days × ~250 bytes = **~91MB/year** in
  `waiting_sessions`.

→ Easily fits in any Mongo Atlas free tier; no archival policy needed for
v1. A TTL index could be added on `waiting_sessions.timestamp` if retention
becomes a concern (Δ, not v1).
