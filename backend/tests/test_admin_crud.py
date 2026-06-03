"""Phase J — Admin CRUD tests (Phase D')."""
from __future__ import annotations

import pytest

pytestmark = pytest.mark.asyncio


async def test_create_permanent_table(client):
    """CRUD-01: Create permanent table"""
    r = await client.post("/api/tables", json={"code": "TEST-001", "section": 0, "sort_order": 999})
    assert r.status_code == 201
    body = r.json()
    assert body["code"] == "TEST-001"
    assert body["is_dynamic"] is False
    assert body["categories"] == []
    assert body["status"] == "available"


async def test_create_duplicate_409(client):
    """CRUD-02: Duplicate code → 409"""
    await client.post("/api/tables", json={"code": "DUP-PERM"})
    r = await client.post("/api/tables", json={"code": "DUP-PERM"})
    assert r.status_code == 409


async def test_update_table_metadata(client):
    """CRUD-03: Update section/sort_order"""
    await client.post("/api/tables", json={"code": "UPD-001", "section": 0, "sort_order": 1})
    r = await client.put("/api/tables/UPD-001", json={"section": 2, "sort_order": 50})
    assert r.status_code == 200
    assert r.json()["section"] == 2
    assert r.json()["sort_order"] == 50


async def test_update_nonexistent_404(client):
    """CRUD-04: Update non-existent → 404"""
    r = await client.put("/api/tables/NOPE-999", json={"section": 1})
    assert r.status_code == 404


async def test_delete_available_table(client):
    """CRUD-05: Delete available table → 204"""
    await client.post("/api/tables", json={"code": "DEL-AVAIL"})
    r = await client.delete("/api/tables/DEL-AVAIL")
    assert r.status_code == 204


async def test_delete_occupied_without_force_409(client, set_status):
    """CRUD-06: Delete occupied without force → 409"""
    await client.post("/api/tables", json={"code": "DEL-OCC"})
    await set_status("DEL-OCC", "occupied")
    r = await client.delete("/api/tables/DEL-OCC")
    assert r.status_code == 409


async def test_delete_occupied_with_force(client, set_status):
    """CRUD-07: Delete occupied with ?force=true → 204"""
    await client.post("/api/tables", json={"code": "DEL-FORCE"})
    await set_status("DEL-FORCE", "occupied")
    r = await client.delete("/api/tables/DEL-FORCE?force=true")
    assert r.status_code == 204


async def test_delete_nonexistent_404(client):
    """CRUD-08: Delete non-existent → 404"""
    r = await client.delete("/api/tables/NOPE-999")
    assert r.status_code == 404
