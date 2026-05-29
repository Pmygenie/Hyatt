"""Phase C — repository round-trip tests."""
from __future__ import annotations

from datetime import datetime, timezone

import pytest

from models.app_state import AppStateDoc
from models.enums import Category, LocationType, TableStatus, WaitingSessionType
from models.tables import TableDoc
from models.waiting_sessions import WaitingSessionDoc
from repositories.app_state_repo import AppStateRepository
from repositories.tables_repo import TablesRepository
from repositories.waiting_sessions_repo import WaitingSessionsRepository

pytestmark = pytest.mark.asyncio


# ── TablesRepository ──────────────────────────────────────────────────────

async def test_tables_repo_count(seeded_db):
    repo = TablesRepository(seeded_db)
    assert await repo.count() == 177


async def test_tables_repo_get_by_code_roundtrip(seeded_db):
    repo = TablesRepository(seeded_db)
    t = await repo.get_by_code("R#012")
    assert t is not None
    assert t.code == "R#012"
    assert t.is_dynamic is False
    assert t.section == 0
    assert t.sort_order == 12
    assert t.status == TableStatus.available.value
    assert t.categories == []
    # Bookkeeping is set
    assert isinstance(t.created_at, datetime)
    assert isinstance(t.updated_at, datetime)


async def test_tables_repo_missing(seeded_db):
    repo = TablesRepository(seeded_db)
    assert await repo.get_by_code("R#999") is None


async def test_tables_repo_list_all_sorted(seeded_db):
    repo = TablesRepository(seeded_db)
    items = await repo.list_all()
    codes = [t.code for t in items]
    assert codes == sorted(codes, key=lambda c: int(c[2:]))
    assert codes[0] == "R#001"
    assert codes[-1] == "R#439"


async def test_tables_repo_upsert_dynamic(seeded_db):
    repo = TablesRepository(seeded_db)
    doc = TableDoc(
        code="WC-1",
        is_dynamic=True,
        section=None,
        sort_order=None,
        status=TableStatus.available,
        version=0,
    )
    saved = await repo.upsert_by_code(doc)
    assert saved is not None
    assert saved.code == "WC-1"
    assert saved.is_dynamic is True
    # Re-upsert is idempotent (no exception, same code).
    again = await repo.upsert_by_code(doc)
    assert again.code == "WC-1"
    assert await repo.count() == 178


# ── AppStateRepository ────────────────────────────────────────────────────

async def test_app_state_repo_get_default(seeded_db):
    repo = AppStateRepository(seeded_db)
    state = await repo.get()
    assert state is not None
    assert state.id == "global"
    assert state.breakfast_started is False
    assert state.selected_tables == []
    assert state.active_category_filters == []


async def test_app_state_repo_patch(seeded_db):
    repo = AppStateRepository(seeded_db)
    state = await repo.patch(
        breakfast_started=True,
        selected_tables=["R#001", "R#002"],
        active_category_filters=[Category.vip.value],
    )
    assert state.breakfast_started is True
    assert state.selected_tables == ["R#001", "R#002"]
    assert state.active_category_filters == ["vip"]

    # Second patch keeps unchanged fields.
    state2 = await repo.patch(breakfast_started=False)
    assert state2.breakfast_started is False
    assert state2.selected_tables == ["R#001", "R#002"]


async def test_app_state_repo_ensure_default_idempotent(seeded_db):
    repo = AppStateRepository(seeded_db)
    await repo.ensure_default()
    await repo.ensure_default()
    n = await seeded_db.app_state.count_documents({})
    assert n == 1


# ── WaitingSessionsRepository ─────────────────────────────────────────────

async def test_waiting_sessions_insert_and_query(seeded_db):
    repo = WaitingSessionsRepository(seeded_db)

    base = datetime(2026, 1, 10, 8, 0, tzinfo=timezone.utc)
    docs = [
        WaitingSessionDoc(
            table_code="R#012",
            seconds=120,
            timestamp=base,
            type=WaitingSessionType.waiting,
            adult=2, children=2,
            location_type=LocationType.indoor,
        ),
        WaitingSessionDoc(
            table_code="R#012",
            seconds=300,
            timestamp=base.replace(hour=9),
            type=WaitingSessionType.occupied,
        ),
        WaitingSessionDoc(
            table_code="R#117",
            seconds=60,
            timestamp=base,
            type=WaitingSessionType.waiting,
        ),
    ]
    for d in docs:
        await repo.insert(d)
    assert await repo.count() == 3

    # Range query (full day) returns all 3.
    end = base.replace(hour=23, minute=59, second=59)
    all_in_range = await repo.find_between(base, end)
    assert len(all_in_range) == 3

    # Filter by table_code.
    only_012 = await repo.find_between(base, end, table_code="R#012")
    assert len(only_012) == 2
    assert {s.type for s in only_012} == {
        WaitingSessionType.waiting.value,
        WaitingSessionType.occupied.value,
    }


async def test_waiting_sessions_rejects_zero_seconds(seeded_db):
    """Schema validator must enforce seconds >= 1."""
    from pymongo.errors import WriteError

    with pytest.raises(WriteError):
        await seeded_db.waiting_sessions.insert_one({
            "table_code": "R#012",
            "seconds": 0,
            "timestamp": datetime.now(timezone.utc),
            "type": "waiting",
            "created_at": datetime.now(timezone.utc),
        })
