"""Phase J — Table query endpoint tests."""
from __future__ import annotations

import pytest

pytestmark = pytest.mark.asyncio


async def test_list_all_tables(client):
    """QRY-01: List all tables (unfiltered) → 177"""
    r = await client.get("/api/tables")
    assert r.status_code == 200
    assert len(r.json()) == 177


async def test_filter_by_status(client, set_status):
    """QRY-02: Filter by status=reserved"""
    await set_status("R#001", "reserved")
    r = await client.get("/api/tables?status=reserved")
    assert r.status_code == 200
    data = r.json()
    assert len(data) >= 1
    assert all(t["status"] == "reserved" for t in data)


async def test_filter_by_category(client):
    """QRY-03: Filter by category=vip"""
    await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#001"], "category": "vip", "add": True},
    )
    r = await client.get("/api/tables?category=vip")
    assert r.status_code == 200
    data = r.json()
    assert len(data) >= 1
    assert all("vip" in t["categories"] for t in data)


async def test_filter_by_is_dynamic(client):
    """QRY-04: Filter by is_dynamic=true"""
    await client.post("/api/tables/dynamic", json={"name": "DYN-Q1"})
    r = await client.get("/api/tables?is_dynamic=true")
    assert r.status_code == 200
    data = r.json()
    assert len(data) >= 1
    assert all(t["is_dynamic"] is True for t in data)


async def test_search_code_contains(client):
    """QRY-05: Search by code_contains=012"""
    r = await client.get("/api/tables?code_contains=012")
    assert r.status_code == 200
    data = r.json()
    assert len(data) >= 1
    assert all("012" in t["code"] for t in data)


async def test_get_single_table(client):
    """QRY-06: Get single table by code"""
    r = await client.get("/api/tables/R%23012")
    assert r.status_code == 200
    assert r.json()["code"] == "R#012"


async def test_get_nonexistent_404(client):
    """QRY-07: Non-existent table → 404"""
    r = await client.get("/api/tables/R%23999")
    assert r.status_code == 404


async def test_healthz(client):
    """HLT-01: Health check"""
    r = await client.get("/api/healthz")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"
