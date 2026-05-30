# 21 — Dual-Mode Architecture (Local + API/POS)

> Approved by the customer. This document defines the configuration-based
> dual-mode architecture that allows the system to operate in **Local mode**
> (tables managed directly) or **API/POS mode** (tables synced via WebSocket
> with a restaurant POS system).

## 1. Overview

The system supports two operational modes, selected via a configuration flag:

| | Mode A — Local/Direct | Mode B — API/POS (Two-Way WebSocket) |
|---|---|---|
| **Table source** | Manual add, CSV/XLSX bulk upload | Fetched from POS API |
| **Status ownership** | App is the single source of truth | Shared: POS for physical reality, App for planning |
| **Sync mechanism** | None (self-contained) | Two-way WebSocket |
| **MongoDB role** | Source of truth | Cache + local enrichment |
| **When built** | Phase D / D' (now) | Future phase (post-v1) |

The architecture is designed so that switching modes requires **zero changes**
to the service layer, REST endpoints, or frontend.

## 2. Configuration

```
table_source: "local" | "api"
```

Stored in `app_state` (runtime-switchable) or environment variable
(deploy-level). Default: `"local"`.

When `table_source` changes, the system resolves a different `TableProvider`
implementation. All downstream consumers are unaware of the switch.

## 3. Provider Pattern

### 3.1 Layer diagram

```
┌─────────────────────────────────────────────────┐
│                   FRONTEND                       │
│  React + Zustand + TanStack Query + WebSocket    │
│  (Identical in both modes — doesn't know which)  │
├─────────────────────────────────────────────────┤
│                  REST LAYER                       │
│  Routers (thin HTTP handlers)                    │
├─────────────────────────────────────────────────┤
│                 SERVICE LAYER                     │
│  TableService (State Machine + Business Rules)   │
│  (Identical in both modes — talks to Provider)   │
├─────────────────────────────────────────────────┤
│               PROVIDER LAYER                     │
│  ┌─────────────┐    ┌────────────────────┐      │
│  │LocalProvider │    │   APIProvider      │      │
│  │(Direct Mongo)│    │(Mongo Cache + WS)  │      │
│  └─────────────┘    └────────────────────┘      │
├─────────────────────────────────────────────────┤
│                  DATA LAYER                      │
│  MongoDB (source of truth OR cache, per mode)    │
└─────────────────────────────────────────────────┘
```

### 3.2 Provider interface (Protocol)

Both providers implement the same contract:

```python
class TableProvider(Protocol):
    async def get_all(self, filters: TableFilters | None = None) -> list[TableDoc]: ...
    async def get_by_code(self, code: str) -> TableDoc | None: ...
    async def create(self, data: TableCreatePayload) -> TableDoc: ...
    async def update(self, code: str, data: dict, expected_version: int) -> TableDoc: ...
    async def delete(self, code: str, force: bool = False) -> bool: ...
    async def update_status(self, code: str, new_status: str, expected_version: int, fields: dict) -> TableDoc: ...
    async def bulk_import(self, records: list[dict]) -> BulkImportResult: ...
```

### 3.3 Provider resolution

```python
def get_provider(db, app_state) -> TableProvider:
    if app_state.table_source == "api":
        return APIProvider(db, ws_manager)
    return LocalProvider(db)
```

The `TableService` receives the provider via dependency injection.

## 4. Mode A — Local/Direct (Phase D)

```
┌──────────┐      ┌──────────────┐      ┌──────────┐
│ Frontend  │─HTTP─│  TableService │─────│ MongoDB  │
│ (React)   │      │ (State Machine)│     │ (Source  │
│           │      │               │      │ of Truth)│
└──────────┘      └──────────────┘      └──────────┘
```

- **Source of truth**: MongoDB
- **Table creation**: Manual add + CSV/XLSX bulk upload via `/admin/tables`
- **Status transitions**: Hostess triggers actions -> Service validates state machine -> MongoDB updated
- **Concurrency**: Optimistic locking via `version` field
- **No external dependencies**: Fully self-contained

### Data flow (Local Mode)

```
Hostess clicks "Reserve Table 4A"
  -> Frontend POST /api/tables/4A/reserve
    -> TableService.reserve(code="4A", version=3)
      -> LocalProvider.update_status("4A", "reserved", expected_version=3)
        -> MongoDB: update where version=3, set version=4
          -> Success: Return updated table
  -> Frontend re-renders table as reserved
```

## 5. Mode B — API/POS Two-Way WebSocket Sync (Future)

```
┌──────────┐       ┌──────────────┐       ┌───────────┐       ┌──────────┐
│ Frontend  │─HTTP──│ TableService  │──────│ APIProvider│──WS──│ POS System│
│ (React)   │  &    │(State Machine)│      │ (Sync Mgr) │      │ (External)│
│           │<─WS──│               │      │            │      │           │
└──────────┘       └──────────────┘       └─────┬──────┘      └──────────┘
                                                │
                                           ┌────▼─────┐
                                           │ MongoDB   │
                                           │ (Cache +  │
                                           │  Local    │
                                           │  State)   │
                                           └──────────┘
```

### 5.1 Three communication channels

| Channel | Direction | Purpose |
|---|---|---|
| **POS -> App (Inbound WS)** | POS pushes to your backend | Table status changes from POS (walk-in seated, bill closed, etc.) |
| **App -> POS (Outbound WS)** | Your backend pushes to POS | Hostess actions (reserve, assign, clear) sent back to POS |
| **App -> Frontend (Broadcast WS)** | Backend pushes to browser | Real-time UI updates regardless of which side triggered the change |

### 5.2 Data flow — POS initiates a change

```
POS marks Table 7B as "occupied" (walk-in customer)
  -> POS WebSocket sends: { table: "7B", status: "occupied", pos_timestamp: ... }
    -> APIProvider receives event
      -> Conflict check: Is 7B currently "reserved" in our app?
        -> If no conflict: Update MongoDB cache, bump version
        -> If conflict: Apply resolution strategy (see section 7)
      -> Broadcast to Frontend WS: "Table 7B is now occupied"
  -> Frontend re-renders in real-time
```

### 5.3 Data flow — Hostess initiates a change (two-way sync)

```
Hostess clicks "Reserve Table 7B"
  -> Frontend POST /api/tables/7B/reserve
    -> TableService.reserve(code="7B", version=5)
      -> APIProvider.update_status("7B", "reserved", expected_version=5)
        -> Step 1: Update local MongoDB (optimistic, version -> 6)
        -> Step 2: Push to POS via WebSocket: { action: "reserve", table: "7B" }
        -> Step 3: Wait for POS ACK (with timeout)
          -> ACK received: Confirmed. Done.
          -> NACK/timeout: Roll back local MongoDB to version 5, notify frontend
      -> Broadcast to Frontend WS: "Table 7B is now reserved"
  -> Frontend re-renders
```

## 6. MongoDB Role Per Mode

| | Mode A (Local) | Mode B (API/POS) |
|---|---|---|
| **Tables collection** | Source of truth | Cache + local enrichment |
| **What's stored** | Full table data | POS data + local fields (categories, hostess notes, wait-list) |
| **Who writes status** | App only | Both POS sync + App (with conflict resolution) |
| **Version field** | Optimistic lock for concurrent users | Optimistic lock + sync sequence tracking |
| **Extra fields (API mode only)** | N/A | `pos_id`, `last_pos_sync`, `sync_status`, `pending_outbound` |

### 6.1 Additional fields for API mode (future)

These fields are **not added in Phase D**. They will be added when
Mode B is implemented:

```python
# Added to TableDoc when API mode is built
pos_id: str | None = None             # External POS table identifier
last_pos_sync: datetime | None = None  # Last successful sync timestamp
sync_status: str = "synced"            # "synced" | "pending" | "conflict" | "offline"
pending_outbound: dict | None = None   # Queued action to push to POS
```

## 7. Conflict Resolution Strategy (API Mode)

**General principle**: POS wins on physical status (it reflects what's
actually happening at the restaurant). App wins on reservation/planning
data (POS doesn't know about future reservations made through the
hostess app).

| Scenario | Resolution |
|---|---|
| POS says occupied, App says reserved | **POS WINS** — physical reality trumps digital reservation |
| POS says available, App says occupied | **POS WINS** — table was cleared at the physical location |
| Both say same status | **No conflict** — merge metadata (timestamps, notes) |
| POS is DOWN | **APP takes over** as temporary source of truth (fallback to local mode). Queue outbound changes. Reconcile on reconnect |

### 7.1 Offline/fallback behaviour

When the POS WebSocket connection drops:

1. `sync_status` for all tables set to `"offline"`
2. System automatically falls back to **local-like** behaviour
3. All hostess actions are queued in `pending_outbound`
4. On reconnect: replay queued actions, then reconcile state
5. Frontend shows a "POS Disconnected" banner

## 8. Frontend WebSocket Layer

The frontend connects to a **single WebSocket endpoint** from your backend:

```
Frontend <--WS--> Your Backend <--WS--> POS (only in API mode)
```

- **Local mode**: Backend broadcasts status changes after each HTTP mutation
- **API mode**: Backend broadcasts changes whether they came from hostess actions or POS sync events

The **frontend code is identical in both modes** — it just listens on the
WebSocket for table updates and re-renders. It never connects directly to
the POS.

## 9. POS Adapter Layer (Future)

Different POS systems will have different WebSocket protocols, message
formats, and authentication methods. The `APIProvider` will use an
adapter pattern:

```
APIProvider
  -> POSAdapter (abstract)
      -> HyattPOSAdapter    (specific POS implementation)
      -> GenericPOSAdapter   (fallback for standard protocols)
```

Each adapter translates POS-specific messages into the internal
`TableDoc` model. This is a future-phase concern — documented here
so the architecture accounts for it.

## 10. What Phase D Builds (With Dual-Mode in Mind)

Phase D builds **only the Local Provider** but structures the code
so that adding the API Provider later requires **zero changes** to:

- `TableService` (state machine / business rules)
- REST routers
- Frontend

Specifically, Phase D will:

1. Define the `TableProvider` protocol (abstract interface)
2. Implement `LocalProvider` (MongoDB-direct)
3. Build `TableService` that depends on the provider interface
4. Add `table_source` to the config model (default: `"local"`)
5. Wire provider resolution in the dependency injection

## 11. Configuration Model

```python
# In app_state or config
class SystemConfig:
    table_source: Literal["local", "api"] = "local"
    # Future: pos_ws_url, pos_api_key, sync_interval, etc.
```

The `table_source` flag can be:
- **Environment variable**: Set at deploy time, requires restart
- **app_state field**: Changeable at runtime via admin endpoint

For v1, it's a config/env setting defaulting to `"local"`. Runtime
switching will be added when Mode B is implemented.
