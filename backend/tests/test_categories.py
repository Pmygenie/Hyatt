"""Phase J — Categories bulk update tests."""
from __future__ import annotations

import pytest

pytestmark = pytest.mark.asyncio


async def test_add_vip_to_tables(client):
    """CAT-01: Add VIP to 3 tables"""
    r = await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#001", "R#002", "R#003"], "category": "vip", "add": True},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["matched"] == 3
    assert body["modified"] == 3

    # Verify
    r2 = await client.get("/api/tables/R%23001")
    assert "vip" in r2.json()["categories"]


async def test_add_vip_idempotent(client):
    """CAT-02: Adding VIP again → modified=0"""
    await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#004"], "category": "vip", "add": True},
    )
    r = await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#004"], "category": "vip", "add": True},
    )
    assert r.status_code == 200
    assert r.json()["modified"] == 0


async def test_remove_category(client):
    """CAT-03: Remove VIP"""
    await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#005"], "category": "vip", "add": True},
    )
    r = await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#005"], "category": "vip", "add": False},
    )
    assert r.status_code == 200
    r2 = await client.get("/api/tables/R%23005")
    assert "vip" not in r2.json()["categories"]


async def test_multiple_categories(client):
    """CAT-04: Add VIP + Email to same table"""
    await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#006"], "category": "vip", "add": True},
    )
    await client.post(
        "/api/tables/categories/bulk",
        json={"codes": ["R#006"], "category": "email", "add": True},
    )
    r = await client.get("/api/tables/R%23006")
    cats = r.json()["categories"]
    assert "vip" in cats
    assert "email" in cats
