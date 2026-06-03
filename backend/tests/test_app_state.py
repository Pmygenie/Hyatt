"""Phase J — App state endpoint tests."""
from __future__ import annotations

import pytest

pytestmark = pytest.mark.asyncio


async def test_get_default_state(client):
    """AS-01: Default app state"""
    r = await client.get("/api/app/state")
    assert r.status_code == 200
    body = r.json()
    assert body["breakfast_started"] is False
    assert body["selected_tables"] == []
    assert body["active_category_filters"] == []


async def test_patch_selected_tables(client):
    """AS-02: Patch selected_tables"""
    r = await client.patch("/api/app/state", json={"selected_tables": ["R#001", "R#002"]})
    assert r.status_code == 200
    assert r.json()["selected_tables"] == ["R#001", "R#002"]


async def test_patch_category_filters(client):
    """AS-03: Patch active_category_filters"""
    r = await client.patch("/api/app/state", json={"active_category_filters": ["vip"]})
    assert r.status_code == 200
    assert r.json()["active_category_filters"] == ["vip"]


async def test_start_breakfast(client):
    """AS-04: Start breakfast"""
    r = await client.post("/api/app/start-breakfast")
    assert r.status_code == 200
    body = r.json()
    assert body["breakfast_started"] is True
    assert body["selected_tables"] == []


async def test_start_breakfast_idempotent(client):
    """AS-05: Start breakfast twice is ok"""
    await client.post("/api/app/start-breakfast")
    r = await client.post("/api/app/start-breakfast")
    assert r.status_code == 200
    assert r.json()["breakfast_started"] is True


async def test_reset_preserves_sessions(client, set_status, seeded_db):
    """AS-06 (C-06): Reset DOES NOT delete waiting_sessions"""
    # Create a session by reserve+assign
    await set_status("R#001", "reserved")
    import asyncio; await asyncio.sleep(1.5)
    await client.post("/api/tables/R%23001/assign", json={"adult": 1})
    count_before = await seeded_db.waiting_sessions.count_documents({})
    assert count_before > 0

    # Reset
    r = await client.post("/api/app/reset")
    assert r.status_code == 200

    count_after = await seeded_db.waiting_sessions.count_documents({})
    assert count_after == count_before, "waiting_sessions must survive reset"


async def test_reset_clears_app_state(client):
    """AS-07: Reset clears app state"""
    await client.post("/api/app/start-breakfast")
    await client.patch("/api/app/state", json={"active_category_filters": ["vip"]})

    r = await client.post("/api/app/reset")
    assert r.status_code == 200
    body = r.json()
    assert body["app_state"]["breakfast_started"] is False
    assert body["app_state"]["selected_tables"] == []
    assert body["app_state"]["active_category_filters"] == []


async def test_reset_tables_to_available(client, set_status):
    """AS-06b: Reset returns all tables to available"""
    await set_status("R#001", "reserved")
    await set_status("R#002", "occupied")

    await client.post("/api/app/reset")

    r1 = await client.get("/api/tables/R%23001")
    r2 = await client.get("/api/tables/R%23002")
    assert r1.json()["status"] == "available"
    assert r2.json()["status"] == "available"
