"""Phase J — Dynamic table lifecycle tests."""
from __future__ import annotations

import pytest

pytestmark = pytest.mark.asyncio


async def test_create_dynamic_auto_name(client):
    """DYN-01: Empty name → WC-1"""
    r = await client.post("/api/tables/dynamic", json={"name": None})
    assert r.status_code == 201
    body = r.json()
    assert body["code"].startswith("WC-")
    assert body["is_dynamic"] is True
    assert body["status"] == "available"


async def test_create_dynamic_custom_name(client):
    """DYN-02: Custom name 'Bar-1'"""
    r = await client.post("/api/tables/dynamic", json={"name": "Bar-1"})
    assert r.status_code == 201
    assert r.json()["code"] == "Bar-1"
    assert r.json()["is_dynamic"] is True


async def test_create_dynamic_duplicate_409(client):
    """DYN-03: Duplicate code → 409"""
    await client.post("/api/tables/dynamic", json={"name": "DUP-1"})
    r = await client.post("/api/tables/dynamic", json={"name": "DUP-1"})
    assert r.status_code == 409


async def test_clear_dynamic_deletes_table(client, set_status, seeded_db):
    """DYN-04: Clear dynamic occupied → table deleted"""
    r = await client.post("/api/tables/dynamic", json={"name": "DEL-1"})
    code = r.json()["code"]
    await set_status(code, "occupied")
    r = await client.post(f"/api/tables/{code}/clear")
    assert r.status_code == 200
    # Table should be gone
    r2 = await client.get(f"/api/tables/{code}")
    assert r2.status_code == 404


async def test_close_dynamic_deletes_table(client, set_status, seeded_db):
    """DYN-05: Close dynamic reserved → table deleted"""
    r = await client.post("/api/tables/dynamic", json={"name": "DEL-2"})
    code = r.json()["code"]
    await set_status(code, "reserved")
    r = await client.post(f"/api/tables/{code}/close", json={"comments": "gone"})
    assert r.status_code == 200
    r2 = await client.get(f"/api/tables/{code}")
    assert r2.status_code == 404


async def test_reset_deletes_all_dynamic(client, set_status, seeded_db):
    """DYN-06: Reset removes all dynamic tables"""
    await client.post("/api/tables/dynamic", json={"name": "RESET-1"})
    await client.post("/api/tables/dynamic", json={"name": "RESET-2"})

    r = await client.post("/api/app/reset")
    assert r.status_code == 200

    # Check dynamic tables are gone
    r = await client.get("/api/tables/RESET-1")
    assert r.status_code == 404
    r = await client.get("/api/tables/RESET-2")
    assert r.status_code == 404
