# 03 — Table State Machine

## 1. States

The single domain entity `Table` has **three states**, defined as
`enum TableStatus` (`main.dart:37`):

| Enum value | Index (persisted!) | UI label | Border colour | Background |
|------------|-------------------|----------|---------------|------------|
| `available` | **0** | "Empty" / "Not Arrived" | grey (or category) | grey-100 (or category 20%) |
| `occupied` | **1** | "Seated" | green | green-100 |
| `reserved` | **2** | "Waiting" | yellow | yellow-100 |

> **⚠ Migration contract:** the on-disk `status` was serialised as the **enum
> integer index** (see `_saveTableState` → `table.status.index`, line 392).
> Therefore Mongo MUST persist `status` as a **string** (`"available"`,
> `"occupied"`, `"reserved"`) but the **seed script** must perform a
> one-time conversion from the legacy integer index. See §07.

## 2. Allowed transitions (with side effects)

```
                        Start (any time)
                            │
                ┌───────────┴──────────┐
                ▼                       ▼
        ┌──────────────┐     ┌───────────────────┐
        │   AVAILABLE  │     │  AVAILABLE (NR)   │  ← dynamic table
        └──────┬───────┘     └──────────┬────────┘
               │  Reserve              │ Reserve
               ▼                       ▼
          ┌──────────────┐  ◄── Reserve from Occupied (§2.10)
          │   RESERVED   │
          └──┬───────┬───┘
   Assign (✦)│       │ Close
       (✚ saves     ▼
        waiting     ┌──────────────┐
        session)    │   AVAILABLE  │  ← if dynamic table, REMOVED from list
                    └──────────────┘
              │
              ▼
        ┌──────────────┐
        │   OCCUPIED   │
        └──┬─────┬─────┘
   Reassign│     │  Reserve from Occupied (✦)
   (resets │     ▼  (✚ writes occupied duration
   timer + │   ┌──────────────┐    to waiting session, then
   guests; │   │   RESERVED   │    moves back to reserved)
   stays   │   └──────────────┘
   occupied)
           ▼
        ┌──────────────┐
        │   OCCUPIED   │
        └──────────────┘   ← Clear (inline) returns to AVAILABLE
                                 (NO waiting session written, see Risk R-02)
                                 If dynamic: REMOVED from list
```

Legend:
- `✦` — transitions that **write a waiting session**.
- `✚` — appended to `waiting_time_<id>` or `waitingtime_<id>` key
  (see bug R-01 in §11).

## 3. Transition matrix (compact)

| From → To       | Trigger (UI button) | Validates? | Saves waiting session? | Dynamic-table side effect |
|-----------------|---------------------|-----------|------------------------|---------------------------|
| Available → Reserved   | `Reserve`  | none | no  | — |
| Available → Occupied   | `Assign`   | none | no  | — |
| Reserved → Occupied    | `Assign`   | none | **yes** (`waitingStartTime → now`) | — |
| Reserved → Available   | `Close`    | **comment must be non-empty** | no  | If dynamic → removed |
| Occupied → Reserved    | `Reserve`  | none | **yes** (`occupiedTime → now`) | — |
| Occupied → Occupied    | `Reassign` | none | **yes** (`occupiedTime → now`) | — |
| Occupied → Available   | `Clear` (inline footer) | none | **no** | If dynamic → removed |
| (any) → Available      | `Reset` (global)     | confirmation dialog | no | All dynamic tables removed |

### Restricted transitions

The following transitions are **not possible** through the UI (no button maps
to them). The migration backend must also forbid them:

- Available → Available (no-op; would be a button-mash)
- Reserved → Reserved (only via "Reserve from Occupied" — never directly)
- Occupied → Occupied via Assign (only via "Reassign")
- Any backwards transition from Available without going through the dialog
  (the inline `+` icon on the available card just opens the dialog).

## 4. Field lifecycle per transition

This is the **single most important table** in this entire document.
Implementing it faithfully = preserving feature parity.

| Field | Available | Reserved | Occupied |
|-------|-----------|----------|----------|
| `id` | unchanged | unchanged | unchanged |
| `status` | `available` | `reserved` | `occupied` |
| `guests` | `null` (cleared) | from form / kept | from form / kept |
| `items` | `null` | `null` | `0` on assign |
| `elapsedTime` | `null` | `null` | `"0 Min"` initially, then updated by timer to `"<minutes> Min"` |
| `billAmount` | `null` | `null` | `"₹0"` on assign |
| `reservationTime` | `null` | `_getCurrentTime()` (e.g. `"9:42 AM"`) | unchanged from reservation |
| `occupiedTime` | `null` | `null` (set to null on Reserve-from-Occupied too) | `DateTime.now()` on assign / reassign |
| `tableNumber` | `null` | from form (trim; empty → null) | from form / kept |
| `waitingStartTime` | `null` | `DateTime.now()` | `null` (cleared on assign) |
| `waitingTime` | `null` | `"0s"` initially, then timer updates (`"<m> Min <s>s"` or `"<s>s"`) | `null` |
| `adult` | `null` | from form | from form / kept |
| `children` | `null` | from form | from form / kept |
| `locationType` | `null` | `"indoor"` / `"outdoor"` / `null` | kept |
| `comments` | `null` | **cleared on Reserve** (line 3547) | trimmed comment or `null` |
| `isDynamic` | unchanged | unchanged | unchanged |

### Worked example: Reserved → Occupied (the most important transition)

`main.dart:3555-3584` (`_handleAssign`) does (in order):

```dart
// 1. Snapshot the "before" status for the parent callback
final wasReserved = _currentTable.status == TableStatus.reserved;

// 2. Mutate the table
_currentTable.guests        = persons ?? _currentTable.guests;
_currentTable.tableNumber   = trimmedTableNumber.isEmpty ? null : trimmedTableNumber;
_currentTable.adult         = adult ?? _currentTable.adult;
_currentTable.children      = children ?? _currentTable.children;
_currentTable.locationType  = _selectedLocation ?? _currentTable.locationType;
_currentTable.status        = TableStatus.occupied;
_currentTable.occupiedTime  = DateTime.now();
_currentTable.items         = 0;
_currentTable.elapsedTime   = "0 Min";
_currentTable.billAmount    = "₹0";
_currentTable.waitingStartTime = null;
_currentTable.waitingTime      = null;
_currentTable.comments      = comment.isEmpty ? null : comment;

// 3. Persist via parent
await widget.onUpdate(_currentTable, wasReserved);
// → parent reads oldTable.waitingStartTime to compute the waitingDuration,
//   then calls _saveWaitingTime(id, durationSec) BEFORE setState/_saveTableState
```

**This 3-step ordering matters**: the parent reads the **OLD** `waitingStartTime`
from `tables[index]` *before* overwriting it with the new occupied state.

In the migration the FastAPI service must:
1. Load the persisted table doc.
2. If `old.status == "reserved"`, compute `wait_seconds`.
3. Insert into `waiting_sessions`.
4. Update the table doc.

All four steps in a single Mongo transaction (or, since Mongo's not always in
replica mode, in a careful order that is **idempotent on retry**).

## 5. Validations

| Validation | Where | Trigger |
|-----------|-------|---------|
| **Comment required to Close** | `_handleClose` line 3588-3594 | Only when `status == reserved` |
| **Numeric input parsing** | `int.tryParse(...)` in handlers | Silently null on invalid |
| **Trim empty table number → null** | All handlers | `text.trim().isEmpty ? null : text.trim()` |
| **Location radio buttons** | UI only — no required validation | Optional |
| **Dynamic table empty name → default** | `_showAddDynamicTableDialog` line 2087-2092 | `"WC-<N+1>"` |
| **Reset confirmation** | `_showResetConfirmation` line 2666-2722 | Yes/No dialog |

Validations the Flutter app does **NOT** enforce (and we will preserve the
gap unless explicitly asked):

- ❌ `adult >= 0` (no clamp; negative numbers are technically accepted)
- ❌ `tableNumber` uniqueness across tables
- ❌ Mutual exclusion between `adult` and `guests` (the model has both)
- ❌ `id` uniqueness when adding a dynamic table (you could create two
  `"WC-3"`s manually if you typed it)

## 6. Side effects (cross-cutting)

| Side effect | Triggered by | Implementation |
|------------|--------------|----------------|
| **`tables_state` write** | Every transition | `_saveTableState()` |
| **`breakfast_started` etc. write** | Categories / filters / start-breakfast | `_saveBreakfastState()` |
| **Waiting session append** | Reserved→Occupied, Occupied→Reserved, Occupied→Occupied (reassign) | `_saveWaitingTime` (parent) or `saveWaitingTime` (dialog) |
| **Dynamic table removal** | Dynamic table moves to `available` via dialog | `tables.removeAt(index)` (line 2861) |
| **Timer tick** | Every 1s | Updates `elapsedTime` for occupied; `waitingTime` for reserved |
| **Search rebuild** | Every keystroke | `setState({})` listener (line 304) |

## 7. Idempotency considerations for backend migration

Because the backend will be REST-driven and clients can retry, every state
transition endpoint should be **idempotent or guarded by version**:

- `POST /api/tables/{id}/reserve` — accepts only if current status is
  `available`; returns `409 Conflict` otherwise (with current state).
- `POST /api/tables/{id}/assign` — accepts only if current status is
  `available` or `reserved`.
- `POST /api/tables/{id}/close` — accepts only if `reserved`; requires
  `comments` non-empty.
- `POST /api/tables/{id}/clear` — accepts only if `occupied`.
- `POST /api/tables/{id}/reassign` — accepts only if `occupied`.
- `POST /api/tables/{id}/reserve-from-occupied` — accepts only if `occupied`.

A `version` integer field on the `tables` doc lets clients do optimistic
concurrency control:
```http
If-Match: 17
```
→ `409` if the doc's version is no longer 17.

## 8. Reference table

| Flutter symbol | Lines | Migration target |
|---------------|-------|------------------|
| `enum TableStatus` | `main.dart:37` | Pydantic `class TableStatus(str, Enum)` |
| `class Table` | `main.dart:39-75` | Pydantic `Table(BaseDocument)` |
| `_handleReserve` | `main.dart:3531-3553` | `POST /api/tables/{id}/reserve` |
| `_handleAssign` | `main.dart:3555-3584` | `POST /api/tables/{id}/assign` |
| `_handleClose` | `main.dart:3586-3615` | `POST /api/tables/{id}/close` (require body.comment) |
| `_handleClear` | `main.dart:3617-3638` (dialog version; commented) | unused in v1 dialog |
| `_clearTable` | `main.dart:2640-2664` | `POST /api/tables/{id}/clear` (inline footer) |
| `handleReassign` | `main.dart:3685-3722` | `POST /api/tables/{id}/reassign` |
| `handleReserveFromOccupied` | `main.dart:3641-3682` | `POST /api/tables/{id}/reserve-from-occupied` |
| `_resetAllTables` | `main.dart:2732-2763` | `POST /api/app/reset` |
| `_showAddDynamicTableDialog` | `main.dart:2020-2110` | `POST /api/tables` (dynamic) |
