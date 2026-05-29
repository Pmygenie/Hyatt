# 04 — Data Models

## 1. Source-of-truth: Flutter `class Table`

`main.dart:39-75`:

```dart
enum TableStatus { available, occupied, reserved }

class Table {
  final String id;
  TableStatus status;
  int? guests;
  int? items;
  String? elapsedTime;
  String? billAmount;
  String? reservationTime;
  DateTime? occupiedTime;
  String? tableNumber;
  DateTime? waitingStartTime;
  String? waitingTime;
  int? adult;
  int? children;
  String? locationType;   // "indoor" or "outdoor"
  String? comments;
  bool isDynamic;
}
```

Persisted to SharedPreferences as JSON (per-table) under list key
`tables_state`, with `occupiedTime` and `waitingStartTime` stored as ISO 8601
strings.

## 2. Entity catalogue for the migrated stack

The migration introduces **four MongoDB collections** + one singleton doc.

| Collection | Cardinality | Role |
|-----------|-------------|------|
| `tables` | ~180 static + N dynamic | Authoritative table state |
| `waiting_sessions` | append-only, ~10-200 per day | Per-session waiting / occupied durations |
| `app_state` | 1 doc | Global app flags (breakfast state, active filters) |
| `category_assignments` | (see decision below) | Table ↔ categories link |

### Decision: where do categories live?

The Flutter app uses an in-memory `Map<String, Set<String>> _tableCategories`
persisted as one JSON blob (`table_categories`). For the migrated stack we
have two options:

| Option | Pros | Cons |
|--------|------|------|
| **A — Embed** `categories: string[]` on the `tables` doc | Simpler reads; matches Flutter's mental model | Bulk updates need `$set` on many docs |
| **B — Separate `category_assignments` collection** with `(table_id, category)` rows | Easier auditing, simple bulk ops via `insertMany` | Joins required for table reads |

**Recommendation: Option A (embed)**. The Flutter app already has the data
denormalised; the most common operation is "list tables with their
categories" which is one query in Option A; the bulk-set operation
(§2.2 in workflows) becomes:

```python
db.tables.update_many({"_id": {"$in": ids}}, {"$addToSet": {"categories": "vip"}})
```

## 3. Detailed entity schemas

### 3.1 `tables`

```python
class TableStatus(str, Enum):
    available = "available"
    reserved  = "reserved"
    occupied  = "occupied"

class LocationType(str, Enum):
    indoor  = "indoor"
    outdoor = "outdoor"

class TableDoc(BaseDocument):  # extends BaseDocument (id ↔ _id as str)
    # Identity
    code: str                                # e.g. "R#001" or "WC-3" — UNIQUE
    is_dynamic: bool = False
    section: Optional[int] = None            # 0..4 for regular; None for dynamic
    sort_order: Optional[int] = None         # numeric extracted from code for sort

    # Status
    status: TableStatus = TableStatus.available
    version: int = 0                         # optimistic concurrency

    # Guest payload
    guests: Optional[int] = None             # legacy "persons" total
    adult: Optional[int] = None
    children: Optional[int] = None
    table_number: Optional[str] = None       # free-text label used by hostess
    location_type: Optional[LocationType] = None
    comments: Optional[str] = None
    bill_amount: Optional[str] = None        # "₹0", "₹1500" — KEPT as string for parity
    items: Optional[int] = None

    # Categories (embedded)
    categories: list[str] = Field(default_factory=list)
                                              # subset of {"vip","email","complain"}

    # Timing (server-authoritative — see §16)
    reservation_time: Optional[str] = None    # "9:42 AM" - kept as displayed string for parity
    waiting_start_time: Optional[datetime] = None
    occupied_time: Optional[datetime] = None

    # NOTE: `elapsedTime` and `waitingTime` (the human-formatted strings) are
    # NOT stored — they are **computed on the client** from start times,
    # exactly the same as the Flutter timer does. This eliminates persistence
    # drift on restart.

    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    updated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
```

#### Indexes

| Index | Purpose |
|-------|---------|
| `{ code: 1 }` UNIQUE | Lookup by code |
| `{ status: 1, sort_order: 1 }` | Filtered grid queries (Not Arrived / Waiting / Seated) |
| `{ is_dynamic: 1 }` | NR section query |
| `{ "categories": 1 }` (multikey) | Category filter |

#### Field migration map (Flutter → Mongo)

| Flutter (Dart) | Mongo | Notes |
|----------------|-------|-------|
| `id` (`"R#001"`) | `code` | We rename to avoid clashing with Mongo `_id` (`ObjectId`) |
| `status` (enum index 0/1/2) | `status` (string) | One-time mapping during seed |
| `guests` | `guests` | nullable |
| `items` | `items` | nullable |
| `elapsedTime` | — | **NOT persisted server-side**; derived |
| `billAmount` | `bill_amount` | string for parity |
| `reservationTime` | `reservation_time` | string for parity |
| `occupiedTime` (ISO 8601) | `occupied_time` (BSON datetime, UTC) | |
| `tableNumber` | `table_number` | |
| `waitingStartTime` (ISO 8601) | `waiting_start_time` (BSON datetime, UTC) | |
| `waitingTime` | — | derived |
| `adult` | `adult` | |
| `children` | `children` | |
| `locationType` | `location_type` | enum |
| `comments` | `comments` | |
| `isDynamic` | `is_dynamic` | |

### 3.2 `waiting_sessions`

Append-only ledger of timed events. Powers the report screen.

```python
class WaitingSessionType(str, Enum):
    waiting   = "waiting"    # reserved -> occupied duration
    occupied  = "occupied"   # occupied -> reserved/reassign duration

class WaitingSession(BaseDocument):
    table_code: str                  # e.g. "R#012"
    seconds: int                     # duration in whole seconds (>0)
    timestamp: datetime              # when the session ENDED (UTC)
    type: WaitingSessionType = WaitingSessionType.waiting
                                     # bug-fixed unification of waiting_time_* and waitingtime_*
    # Optional context
    adult: Optional[int] = None
    children: Optional[int] = None
    location_type: Optional[LocationType] = None
    comments: Optional[str] = None
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
```

#### Indexes

| Index | Purpose |
|-------|---------|
| `{ timestamp: 1 }` | Date range filtering |
| `{ table_code: 1, timestamp: 1 }` | Per-room report |
| `{ type: 1, timestamp: 1 }` | Filter waiting vs occupied if needed |

#### Migration from SharedPreferences

The two legacy key prefixes are merged here:

```
SharedPreferences key                     → waiting_sessions doc
─────────────────────────────────────────────────────────────────────
waiting_time_R#012   "55|2024-09-04T10:30:00.000Z"
                                          → { table_code:"R#012",
                                              seconds:55,
                                              timestamp:"2024-09-04T10:30:00Z",
                                              type:"waiting" }

waitingtime_R#012    "180:2024-09-04T11:05:00.000Z"   ← note separator ':' not '|'
                                          → { table_code:"R#012",
                                              seconds:180,
                                              timestamp:"2024-09-04T11:05:00Z",
                                              type:"occupied" }
```

⚠ The legacy `waitingtime_*` key uses `":"` as the seconds/ISO separator
while `waiting_time_*` uses `"|"`. The seed/migration script must handle both.

### 3.3 `app_state` (singleton)

A single document — fixed `_id = "global"` — holding cross-cutting flags:

```python
class AppState(BaseDocument):
    breakfast_started: bool = False
    selected_tables: list[str] = Field(default_factory=list)   # codes
    active_category_filters: list[str] = Field(default_factory=list)
    updated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
```

`selected_tables` is the pre-breakfast multi-select buffer; persisting it
preserves the Flutter parity that a user can multi-select, navigate away
(close the app), come back, and still see the same selection.

The decision to keep this as a **singleton** is deliberate:
- Reflects the Flutter app's single global "session".
- A future multi-tenant version (Risk R-08 mitigation) would key this on a
  `tenant_id` and the singleton becomes per-tenant.

### 3.4 Why no separate `Category` collection?

Categories are an **enumerated set of three values** (`vip`, `email`,
`complain`). They are not user-defined, they have no extra metadata, and they
are immutable for the lifetime of v1. Encoding them as a Python `Enum` plus a
`categories: string[]` on `tables` keeps the schema flat. If the product
later wants user-defined categories with colours/icons, we add a `categories`
collection and reference by ObjectId — but that's a **Δ** for v2.

## 4. ID/code conventions

| Type | Format | Example |
|------|--------|---------|
| Regular table | `R#NNN` (zero-padded 3-digit) | `R#005`, `R#138`, `R#403` |
| Dynamic table | free-text, trimmed | `WC-1`, `Table Smith`, `Bar-2` |
| Internal Mongo `_id` | `ObjectId` (24-hex) | `66ed4a0d…` |

The Flutter app calls the user-facing field `id`; we rename it to **`code`**
in the migration to avoid colliding with `_id` and to make the schema
self-documenting.

## 5. Computed values (derived fields, never persisted)

| Derived | Formula | Where |
|--------|---------|------|
| `elapsed_time_min` | `(now - occupied_time).total_seconds() // 60` | Client tick |
| `waiting_time_str` | `_format_duration(now - waiting_start_time)` | Client tick |
| `guest_total` | `(adult or 0) + (children or 0)` | Card render |
| `section` | from `code`'s numeric extraction (`R#NNN`) | Set once at seed time, never changes for regular tables |
| `sort_order` | `int(re.sub(r"[^0-9]", "", code) or 0)` | Set once at seed time |

## 6. Reference tables for seeders & migration

### 6.1 Regular table seed list

The 180 regular tables (`main.dart:107-294`) by section:

| Section | Range | Count |
|---------|-------|-------|
| 0 | R#001 – R#025 | 25 |
| 1 | R#104 – R#138 | 35 |
| 2 | R#203 – R#241 | 39 |
| 3 | R#301 – R#341 | 41 |
| 4 | R#403 – R#439 | 37 |
| **Total** |  | **177** |

(Some rooms are intentionally **skipped** within ranges — section 1 starts at
104, section 2 starts at 203, etc. The seed list must follow the exact Dart
constructors, not the range bounds.)

### 6.2 Persistence migration map

| Legacy SharedPreferences key | Target Mongo location |
|------------------------------|-----------------------|
| `tables_state` (JSON-list) | One doc per item in `tables` collection |
| `breakfast_started` (bool) | `app_state.breakfast_started` |
| `selected_tables` (list) | `app_state.selected_tables` |
| `active_category_filters` (list) | `app_state.active_category_filters` |
| `table_categories` (JSON object) | Embedded `tables[*].categories` |
| `waiting_time_<id>` (list of `"<sec>\|<ISO>"`) | `waiting_sessions` docs with `type="waiting"` |
| `waitingtime_<id>` (list of `"<sec>:<ISO>"`) | `waiting_sessions` docs with `type="occupied"` |
