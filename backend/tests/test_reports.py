"""Phase J — Report & export tests."""
from __future__ import annotations

from datetime import datetime, timezone, timedelta

import pytest

pytestmark = pytest.mark.asyncio


async def _seed_sessions(db, count=5):
    """Insert test waiting sessions with known values."""
    now = datetime.now(timezone.utc)
    base_date = now.replace(hour=10, minute=0, second=0, microsecond=0)

    sessions = []
    for i in range(count):
        sessions.append({
            "table_code": f"R#{(i % 3) + 1:03d}",
            "seconds": 60 * (i + 1),  # 60, 120, 180, 240, 300
            "timestamp": base_date + timedelta(minutes=i * 10),
            "type": "waiting",
            "adult": 2,
            "children": 0,
            "location_type": "indoor",
            "comments": None,
            "created_at": base_date + timedelta(minutes=i * 10),
        })
    # Also add an occupied-type session
    sessions.append({
        "table_code": "R#001",
        "seconds": 900,
        "timestamp": base_date + timedelta(minutes=60),
        "type": "occupied",
        "adult": 2,
        "children": 0,
        "location_type": None,
        "comments": None,
        "created_at": base_date + timedelta(minutes=60),
    })
    await db.waiting_sessions.insert_many(sessions)
    return sessions


async def test_current_date_report(client, seeded_db):
    """RPT-01: Current-date report with seeded sessions"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date?from={today}&to={today}")
    assert r.status_code == 200
    body = r.json()
    assert "rooms" in body or "rows" in body
    assert "summary" in body


async def test_current_date_empty_range(client, seeded_db):
    """RPT-02: No sessions in date range → empty rows"""
    r = await client.get("/api/reports/current-date?from=2020-01-01&to=2020-01-01")
    assert r.status_code == 200
    body = r.json()
    key = "rooms" if "rooms" in body else "rows"
    assert body[key] == []


async def test_day_wise_report(client, seeded_db):
    """RPT-03: Day-wise report"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/day-wise?from={today}&to={today}")
    assert r.status_code == 200
    body = r.json()
    assert "days" in body


async def test_report_from_gt_to_swapped(client, seeded_db):
    """RPT-04: from > to → auto-swapped (not error)"""
    r = await client.get("/api/reports/current-date?from=2026-12-31&to=2026-01-01")
    assert r.status_code == 200


async def test_report_invalid_date(client):
    """RPT-05: Invalid date format → 422"""
    r = await client.get("/api/reports/current-date?from=not-a-date&to=2026-01-01")
    assert r.status_code == 422


async def test_report_type_waiting_default(client, seeded_db):
    """RPT-06: type=waiting (default) excludes occupied sessions"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date?from={today}&to={today}&type=waiting")
    assert r.status_code == 200
    body = r.json()
    # All sessions in rows should be type=waiting (if exposed in data)
    for row in body.get("rooms", body.get("rows", [])):
        for s in row.get("sessions", []):
            assert s.get("type", "waiting") == "waiting"


async def test_report_type_occupied(client, seeded_db):
    """RPT-07: type=occupied filter"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date?from={today}&to={today}&type=occupied")
    assert r.status_code == 200


async def test_report_type_all(client, seeded_db):
    """RPT-08: type=all includes both"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date?from={today}&to={today}&type=all")
    assert r.status_code == 200


async def test_report_type_invalid(client):
    """RPT-09: type=garbage → 422"""
    r = await client.get("/api/reports/current-date?from=2026-01-01&to=2026-01-01&type=garbage")
    assert r.status_code == 422


# ── Export Tests ────────────────────────────────────────────────────────────


async def test_export_xlsx_current_date(client, seeded_db):
    """EXP-01: XLSX export"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date/export?from={today}&to={today}&format=xlsx")
    assert r.status_code == 200
    assert r.content[:4] == b"PK\x03\x04"  # ZIP magic (XLSX is a ZIP)
    assert "content-disposition" in r.headers


async def test_export_csv_current_date(client, seeded_db):
    """EXP-02: CSV export"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date/export?from={today}&to={today}&format=csv")
    assert r.status_code == 200
    text = r.text
    assert "," in text  # it's CSV


async def test_export_pdf_current_date(client, seeded_db):
    """EXP-03: PDF export"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/current-date/export?from={today}&to={today}&format=pdf")
    assert r.status_code == 200
    assert r.content[:5] == b"%PDF-"


async def test_export_xlsx_day_wise(client, seeded_db):
    """EXP-04: Day-wise XLSX export"""
    await _seed_sessions(seeded_db)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    r = await client.get(f"/api/reports/day-wise/export?from={today}&to={today}&format=xlsx")
    assert r.status_code == 200
    assert r.content[:4] == b"PK\x03\x04"
