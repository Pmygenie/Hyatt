"""Phase C — seed script & schema validator tests."""
from __future__ import annotations

import pytest

pytestmark = pytest.mark.asyncio


async def test_seed_creates_177_tables(seeded_db):
    n = await seeded_db.tables.count_documents({})
    assert n == 177, f"expected 177 regular tables, got {n}"


async def test_seed_section_distribution(seeded_db):
    counts = {}
    async for doc in seeded_db.tables.find({}, {"section": 1}):
        counts[doc["section"]] = counts.get(doc["section"], 0) + 1
    assert counts == {0: 25, 1: 35, 2: 39, 3: 41, 4: 37}


async def test_seed_codes_are_canonical(seeded_db):
    """Every regular code must match R#NNN (3-digit zero-padded)."""
    bad = []
    async for doc in seeded_db.tables.find({}, {"code": 1}):
        c = doc["code"]
        if not (len(c) == 5 and c.startswith("R#") and c[2:].isdigit()):
            bad.append(c)
    assert not bad, f"non-canonical codes: {bad}"


async def test_seed_singleton_app_state(seeded_db):
    docs = await seeded_db.app_state.count_documents({})
    assert docs == 1
    state = await seeded_db.app_state.find_one({"_id": "global"})
    assert state is not None
    assert state["breakfast_started"] is False
    assert state["selected_tables"] == []
    assert state["active_category_filters"] == []


async def test_seed_idempotent(seeded_db):
    """Re-running the seed must NOT duplicate documents."""
    from scripts.seed_v1 import _seed_app_state, _seed_tables

    inserted, present = await _seed_tables(seeded_db)
    assert inserted == 0
    assert present == 177
    app_state_created = await _seed_app_state(seeded_db)
    assert app_state_created is False
    assert await seeded_db.tables.count_documents({}) == 177
    assert await seeded_db.app_state.count_documents({}) == 1


async def test_indexes_present(seeded_db):
    table_indexes = await seeded_db.tables.index_information()
    assert "code_unique" in table_indexes
    assert table_indexes["code_unique"].get("unique") is True
    assert "status_sort" in table_indexes
    assert "is_dynamic" in table_indexes
    assert "categories_multikey" in table_indexes

    ws_indexes = await seeded_db.waiting_sessions.index_information()
    assert "table_ts" in ws_indexes
    assert "ts" in ws_indexes


async def test_unique_code_constraint(seeded_db):
    """Trying to insert a second doc with the same `code` must fail."""
    from datetime import datetime, timezone

    from pymongo.errors import DuplicateKeyError

    with pytest.raises(DuplicateKeyError):
        await seeded_db.tables.insert_one({
            "code": "R#001",
            "is_dynamic": False,
            "section": 0,
            "sort_order": 1,
            "status": "available",
            "version": 0,
            "categories": [],
            "created_at": datetime.now(timezone.utc),
            "updated_at": datetime.now(timezone.utc),
        })


async def test_schema_validator_rejects_bad_status(seeded_db):
    """Validator must refuse a status outside the enum."""
    from datetime import datetime, timezone

    from pymongo.errors import WriteError

    with pytest.raises(WriteError):
        await seeded_db.tables.insert_one({
            "code": "BAD-1",
            "is_dynamic": True,
            "status": "totally_wrong",
            "version": 0,
            "categories": [],
            "created_at": datetime.now(timezone.utc),
            "updated_at": datetime.now(timezone.utc),
        })
