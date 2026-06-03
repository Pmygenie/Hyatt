# 13 — Recommended Python Backend Architecture

## 1. Directory layout

```
/app/backend/
├── server.py                         (FastAPI app factory + lifespan)
├── requirements.txt                  (managed via pip freeze)
├── .env                              (MONGO_URL, DB_NAME, etc. — DO NOT delete keys)
├── core/
│   ├── config.py                     (Settings via pydantic-settings)
│   ├── db.py                         (Motor client + DB handle)
│   ├── errors.py                     (HTTPException helpers)
│   ├── time.py                       (now_utc, parse_iso)
│   └── logging.py
│
├── models/
│   ├── base.py                       (BaseDocument, PyObjectId — per MongoDB adherence rules)
│   ├── tables.py
│   ├── waiting_sessions.py
│   ├── app_state.py
│   └── reports.py                    (response DTOs)
│
├── repositories/
│   ├── tables_repo.py
│   ├── waiting_sessions_repo.py
│   └── app_state_repo.py
│
├── services/                          (business logic)
│   ├── tables_service.py             (Reserve/Assign/Close/Clear/Reassign/Reserve-from-occupied)
│   ├── dynamic_tables_service.py
│   ├── categories_service.py
│   ├── app_state_service.py
│   └── reports_service.py            (current-date, day-wise, export)
│
├── routers/                           (HTTP layer; thin)
│   ├── tables.py
│   ├── app_state.py
│   ├── reports.py
│   ├── categories.py
│   └── health.py
│
├── exports/
│   ├── xlsx_writer.py                (openpyxl)
│   ├── csv_writer.py
│   └── pdf_writer.py                 (reportlab)
│
├── scripts/
│   ├── seed_v1.py                    (idempotent seed of 177 tables + app_state)
│   └── import_shared_preferences.py  (optional one-time importer)
│
└── tests/
    ├── test_state_machine.py
    ├── test_reports.py
    ├── test_filter_search.py
    └── test_concurrency.py
```

## 2. Tech stack

| Concern | Choice |
|---------|--------|
| Framework | **FastAPI** (Pydantic v2) |
| ASGI | **uvicorn** under supervisor |
| Mongo driver | **Motor** (async) |
| Schema | **Pydantic v2** + `BeforeValidator` for `ObjectId → str` |
| Settings | **pydantic-settings** |
| XLSX | **openpyxl** |
| PDF | **reportlab** |
| Time | **pendulum** OR stdlib `datetime` + `zoneinfo` — stdlib is enough |
| Testing | **pytest** + **httpx.AsyncClient** + **pytest-asyncio** |
| Lint | **ruff** |

## 3. Layering rules

```
HTTP   ->  Router          (FastAPI route handlers; thin; validate body, call service)
            |
            v
LOGIC  ->  Service          (orchestration, transaction boundaries, validation)
            |
            v
PROVIDER-> TableProvider    (abstract interface — mode-agnostic)
            |
       +---------+----------+
       |                     |
       v                     v
  LocalProvider         APIProvider (future)
  (Motor/Mongo)         (Mongo cache + WS to POS)
       |                     |
       v                     v
DATA   ->  Repository       (one Motor collection each; no business logic)
            |
            v
DB     ->  MongoDB
```

- Routers **must not** call Motor or providers directly.
- Services compose providers and repositories within a single endpoint.
- Services **never import Motor** — they talk to the provider interface only.
- Providers implement the `TableProvider` protocol (see §3b).
- Repositories return **domain models** (`Table`, etc.), never raw dicts.
- Provider resolution happens at dependency injection time, based on
  `table_source` config flag (see `/app/docs/21_dual_mode_architecture.md`).

### 3b. Provider interface

```python
# providers/base.py
from typing import Protocol

class TableProvider(Protocol):
    async def get_all(self, filters=None) -> list[TableDoc]: ...
    async def get_by_code(self, code: str) -> TableDoc | None: ...
    async def create(self, data: dict) -> TableDoc: ...
    async def update(self, code: str, data: dict, expected_version: int) -> TableDoc: ...
    async def delete(self, code: str, force: bool = False) -> bool: ...
    async def update_status(self, code: str, new_status: str, expected_version: int, fields: dict) -> TableDoc: ...
    async def bulk_import(self, records: list[dict]) -> BulkImportResult: ...
```

Phase D implements `LocalProvider`. Phase B (API/POS) implements `APIProvider`.
The `TableService` is injected with whichever provider the config selects.

## 4. Pydantic foundation (per MongoDB adherence rules)

```python
# models/base.py
from datetime import datetime, timezone
from typing import Any, Annotated, Optional
from bson import ObjectId
from pydantic import BaseModel, ConfigDict, Field, BeforeValidator

def _to_str(v: Any) -> Any:
    if isinstance(v, ObjectId): return str(v)
    return v

PyObjectId = Annotated[str, BeforeValidator(_to_str)]

class BaseDocument(BaseModel):
    model_config = ConfigDict(populate_by_name=True, arbitrary_types_allowed=True)
    id: Optional[PyObjectId] = Field(default=None, alias="_id")

    @classmethod
    def from_mongo(cls, doc: dict | None):
        if doc is None: return None
        return cls.model_validate(doc)

    def to_mongo(self) -> dict:
        d = self.model_dump(by_alias=True, exclude_none=False)
        if d.get("_id") is None:
            d.pop("_id", None)
        return d
```

All datetime fields are **timezone-aware UTC**; we use
`datetime.now(timezone.utc)` (never `datetime.utcnow()`).

## 5. Service interface (key endpoints)

```python
# services/tables_service.py
class TablesService:
    def __init__(self, db: AsyncIOMotorDatabase): ...

    async def list_tables(self, *, code_query: Optional[str] = None,
                          status: Optional[TableStatus] = None,
                          category: Optional[str] = None) -> list[Table]: ...

    async def get_table(self, code: str) -> Table: ...

    async def reserve(self, code: str, body: ReservePayload, version: int) -> Table: ...
    async def assign(self,  code: str, body: AssignPayload,  version: int) -> Table: ...
    async def close(self,   code: str, body: ClosePayload,   version: int) -> Table:
        # raises 422 if not body.comments or not body.comments.strip()
        ...
    async def clear(self,   code: str, version: int) -> Table: ...
    async def reassign(self, code: str, body: AssignPayload, version: int) -> Table: ...
    async def reserve_from_occupied(self, code: str, body: ReservePayload, version: int) -> Table: ...

    async def add_dynamic(self, name: Optional[str]) -> Table: ...      # WC-N default
```

Each mutator follows the §03 §4 field-lifecycle contract.

### Worked example — `reserve`

```python
async def reserve(self, code: str, body: ReservePayload, version: int) -> Table:
    now = now_utc()
    result = await self.db.tables.find_one_and_update(
        {"code": code, "status": "available", "version": version},
        {
            "$set": {
                "status": "reserved",
                "guests": body.adult and body.children and (body.adult + body.children) or None,
                "adult": body.adult,
                "children": body.children,
                "table_number": body.table_number,
                "location_type": body.location_type,
                "comments": None,                    # ← Flutter clears on Reserve
                "reservation_time": format_clock_time(now),
                "waiting_start_time": now,
                "updated_at": now,
            },
            "$inc": {"version": 1},
        },
        return_document=ReturnDocument.AFTER,
    )
    if result is None:
        # Read current state to give the client useful 409 payload
        current = await self.db.tables.find_one({"code": code})
        raise HTTPException(409, detail={"error": "stale_or_invalid_state", "current": Table.from_mongo(current)})
    return Table.from_mongo(result)
```

### Worked example — `assign` with waiting-session write

```python
async def assign(self, code: str, body: AssignPayload, version: int) -> Table:
    now = now_utc()
    old = await self.db.tables.find_one({"code": code, "version": version})
    if old is None:
        raise HTTPException(409, ...)

    was_reserved = old["status"] == "reserved"
    wait_seconds = 0
    if was_reserved and old.get("waiting_start_time"):
        wait_seconds = int((now - old["waiting_start_time"]).total_seconds())

    async with await self.db.client.start_session() as s:
        async with s.start_transaction():
            new_doc = await self.db.tables.find_one_and_update(
                {"code": code, "version": version},
                {
                    "$set": {
                        "status": "occupied",
                        "adult": body.adult if body.adult is not None else old.get("adult"),
                        "children": body.children if body.children is not None else old.get("children"),
                        "table_number": body.table_number if body.table_number is not None else old.get("table_number"),
                        "location_type": body.location_type or old.get("location_type"),
                        "occupied_time": now,
                        "items": 0,
                        "elapsed_time": "0 Min",  # see note below
                        "bill_amount": "₹0",
                        "waiting_start_time": None,
                        "waiting_time": None,
                        "comments": (body.comments or "").strip() or None,
                        "updated_at": now,
                    },
                    "$inc": {"version": 1},
                },
                session=s,
                return_document=ReturnDocument.AFTER,
            )
            if was_reserved and wait_seconds > 0:
                await self.db.waiting_sessions.insert_one({
                    "table_code": code,
                    "seconds": wait_seconds,
                    "timestamp": now,
                    "type": "waiting",
                    "adult": new_doc.get("adult"),
                    "children": new_doc.get("children"),
                    "location_type": new_doc.get("location_type"),
                    "comments": new_doc.get("comments"),
                    "created_at": now,
                }, session=s)
    return Table.from_mongo(new_doc)
```

> **Note on `elapsed_time` / `waiting_time` strings**: we keep them on the
> doc for **diagnostic** purposes (so a Mongo dump is human-readable) but
> the **client never reads them** — it always computes from `occupied_time`
> / `waiting_start_time`. This is the §05 timer parity rule.

## 6. App-state service

```python
# services/app_state_service.py
class AppStateService:
    KEY = "global"  # singleton _id

    async def get(self) -> AppState: ...
    async def patch(self, **fields) -> AppState: ...      # arbitrary subset
    async def start_breakfast(self) -> AppState: ...
    async def reset(self) -> ResetResult:
        """Resets all tables to available, drops dynamic tables, clears
        breakfast flags. Preserves waiting_sessions."""
        ...
```

## 7. Health & readiness

`GET /api/healthz` returns `{"status":"ok"}` if Mongo `ping` succeeds.
Used by Kubernetes liveness probe (already mandated by env).

## 8. Error format

```json
{
  "error": "stale_or_invalid_state",
  "detail": "Table R#012 is not available (current status: reserved)",
  "current": { ...table_doc... }
}
```

Pydantic validation errors → `422` with the standard FastAPI body.

## 9. CORS

```python
# server.py
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],         # preview env is single-origin; same-origin in prod
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

(If we later add JWT auth — option B in §17 — switch to `allow_credentials=True`
and an explicit origin allowlist.)

## 10. Concurrency: optimistic vs. transactional

| Endpoint | Strategy | Why |
|---------|----------|-----|
| Reserve/Assign/Close/Clear/Reassign/Reserve-from-Occupied | **Optimistic CC**: `find_one_and_update({code, version: v}, {$inc version})` | Cheap, single round trip |
| Assign (with waiting session) | **Transaction** if replica set; **two-step** if standalone | Atomicity across two collections |
| Reset all | **Bulk + idempotent**: `update_many` on tables + `delete_many` on dynamic + `update_one` on app_state | Last-writer-wins is OK |
| Bulk categories | `update_many({code: {$in}}, {$addToSet|$pull: {categories: cat}})` | One round trip |

## 11. Configuration knobs

```env
# /app/backend/.env
MONGO_URL=mongodb://localhost:27017
DB_NAME=mygenie_hostess
```

(Do **not** add fallbacks in code; missing env → fail fast.)

## 12. Why this preserves Flutter's behaviour

- Every Flutter action has a 1:1 endpoint.
- Every Flutter field mutation has a Mongo `$set`.
- The "save after setState" rhythm becomes "REST after action".
- The dialog snapshot pattern → version-stamped optimistic CC.
- The two waiting-session key prefixes → unified `type` field.
