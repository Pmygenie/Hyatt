"""Phase J — State machine transition tests.

Covers all 7 happy-path transitions + wrong-state 409 rejections +
optimistic concurrency + field lifecycle assertions.

References:
  - /app/docs/03_table_state_machine.md §3 (transition matrix)
  - /app/docs/15_api_blueprint.md §3.4 (endpoint contracts)
  - Constraints: C-06, C-07, C-15, C-19, C-20
"""
from __future__ import annotations

import asyncio
import re

import pytest

pytestmark = pytest.mark.asyncio

ISO_UTC_RE = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}.*([Zz]|\+00:00)")


# ── Happy Path Transitions ─────────────────────────────────────────────────


async def test_reserve_available_to_reserved(client, set_status):
    """SM-01: Available → Reserved"""
    r = await client.post(
        "/api/tables/R%23001/reserve",
        json={"adult": 2, "children": 1, "table_number": "101", "location_type": "indoor"},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "reserved"
    assert body["adult"] == 2
    assert body["children"] == 1
    assert body["guests"] == 3
    assert body["table_number"] == "101"
    assert body["location_type"] == "indoor"
    assert body["comments"] is None  # cleared on reserve
    assert body["occupied_time"] is None
    assert body["items"] is None
    assert body["bill_amount"] is None
    # C-15, C-19: timestamps are ISO with UTC offset
    assert body["waiting_start_time"] is not None
    assert body["reservation_time"] is not None
    assert ISO_UTC_RE.search(body["waiting_start_time"]), f"Missing UTC offset: {body['waiting_start_time']}"
    # C-07: version incremented
    assert body["version"] >= 1


async def test_assign_available_to_occupied(client, set_status):
    """SM-04: Available → Occupied (no waiting session)"""
    r = await client.post(
        "/api/tables/R%23002/assign",
        json={"adult": 3, "children": 0},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "occupied"
    assert body["adult"] == 3
    assert body["occupied_time"] is not None
    assert body["items"] == 0
    assert body["bill_amount"] == "₹0"
    assert body["waiting_start_time"] is None


async def test_assign_reserved_to_occupied_writes_session(client, set_status, seeded_db):
    """SM-05: Reserved → Occupied + writes waiting_session (type=waiting)"""
    # First reserve
    await set_status("R#003", "reserved")
    import asyncio; await asyncio.sleep(1.5)  # ensure measurable wait duration

    r = await client.post(
        "/api/tables/R%23003/assign",
        json={"adult": 2},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "occupied"
    assert body["waiting_start_time"] is None
    assert body["occupied_time"] is not None

    # Verify waiting_session was written
    sessions = await seeded_db.waiting_sessions.find({"table_code": "R#003"}).to_list(100)
    assert len(sessions) >= 1
    ws = sessions[-1]
    assert ws["type"] == "waiting"
    assert ws["seconds"] >= 1


async def test_close_reserved_to_available(client, set_status):
    """SM-07: Reserved → Available (requires comment)"""
    await set_status("R#004", "reserved")
    r = await client.post(
        "/api/tables/R%23004/close",
        json={"comments": "no show"},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "available"
    assert body["guests"] is None
    assert body["waiting_start_time"] is None
    assert body["reservation_time"] is None


async def test_clear_occupied_to_available(client, set_status, seeded_db):
    """SM-11: Occupied → Available. NO waiting session written (R-02)."""
    await set_status("R#005", "occupied")
    count_before = await seeded_db.waiting_sessions.count_documents({"table_code": "R#005"})

    r = await client.post("/api/tables/R%23005/clear")
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "available"
    assert body["occupied_time"] is None
    assert body["guests"] is None

    # R-02: no session written on clear
    count_after = await seeded_db.waiting_sessions.count_documents({"table_code": "R#005"})
    assert count_after == count_before


async def test_reassign_occupied_to_occupied(client, set_status, seeded_db):
    """SM-14: Occupied → Occupied (timer resets, writes occupied session)"""
    await set_status("R#006", "occupied")
    import asyncio; await asyncio.sleep(1.5)

    r = await client.post(
        "/api/tables/R%23006/reassign",
        json={"adult": 4},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "occupied"
    assert body["adult"] == 4

    sessions = await seeded_db.waiting_sessions.find({"table_code": "R#006"}).to_list(100)
    assert len(sessions) >= 1
    assert sessions[-1]["type"] == "occupied"


async def test_reserve_from_occupied(client, set_status, seeded_db):
    """SM-17: Occupied → Reserved + writes occupied session"""
    await set_status("R#007", "occupied")
    import asyncio; await asyncio.sleep(1.5)

    r = await client.post(
        "/api/tables/R%23007/reserve-from-occupied",
        json={"adult": 2},
    )
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == "reserved"
    assert body["waiting_start_time"] is not None
    assert body["occupied_time"] is None

    sessions = await seeded_db.waiting_sessions.find({"table_code": "R#007"}).to_list(100)
    assert len(sessions) >= 1
    assert sessions[-1]["type"] == "occupied"


# ── Wrong-State 409 Rejections ──────────────────────────────────────────────


@pytest.mark.parametrize("code,status,endpoint,payload", [
    ("R#010", "reserved", "/api/tables/R%23010/reserve", {"adult": 1}),
    ("R#011", "occupied", "/api/tables/R%23011/reserve", {"adult": 1}),
    ("R#012", "occupied", "/api/tables/R%23012/assign", {"adult": 1}),
    ("R#013", "available", "/api/tables/R%23013/close", {"comments": "x"}),
    ("R#014", "occupied", "/api/tables/R%23014/close", {"comments": "x"}),
    ("R#015", "available", "/api/tables/R%23015/clear", None),
    ("R#016", "reserved", "/api/tables/R%23016/clear", None),
    ("R#017", "available", "/api/tables/R%23017/reassign", {"adult": 1}),
    ("R#018", "reserved", "/api/tables/R%23018/reassign", {"adult": 1}),
    ("R#019", "available", "/api/tables/R%23019/reserve-from-occupied", {"adult": 1}),
    ("R#020", "reserved", "/api/tables/R%23020/reserve-from-occupied", {"adult": 1}),
])
async def test_wrong_state_returns_409(client, set_status, code, status, endpoint, payload):
    """Transition from wrong state must return 409."""
    await set_status(code, status)
    if payload:
        r = await client.post(endpoint, json=payload)
    else:
        r = await client.post(endpoint)
    assert r.status_code == 409, f"Expected 409 for {endpoint} from {status}, got {r.status_code}: {r.text}"


# ── Validation ─────────────────────────────────────────────────────────────


async def test_close_requires_comment(client, set_status):
    """SM-08: Close with empty comment → 422"""
    await set_status("R#021", "reserved")
    r = await client.post("/api/tables/R%23021/close", json={"comments": ""})
    assert r.status_code == 422


# ── Optimistic Concurrency ─────────────────────────────────────────────────


async def test_reserve_with_correct_version(client, set_status, seeded_db):
    """OCC-01: If-Match with current version → 200"""
    table = await seeded_db.tables.find_one({"code": "R#022"})
    version = table["version"]
    r = await client.post(
        "/api/tables/R%23022/reserve",
        json={"adult": 1},
        headers={"If-Match": str(version)},
    )
    assert r.status_code == 200
    assert r.json()["version"] == version + 1


async def test_reserve_with_stale_version(client, set_status, seeded_db):
    """OCC-02: If-Match with stale version → 409"""
    # Reserve once to increment version
    await client.post("/api/tables/R%23023/reserve", json={"adult": 1})
    # Try again with version 0 (stale)
    r = await client.post(
        "/api/tables/R%23023/reserve",
        json={"adult": 1},
        headers={"If-Match": "0"},
    )
    assert r.status_code == 409


# ── Concurrency ────────────────────────────────────────────────────────────


async def test_concurrent_reserve_one_wins(client, set_status):
    """CONC-01: Two parallel reserves → exactly one 200, one 409"""
    results = await asyncio.gather(
        client.post("/api/tables/R%23024/reserve", json={"adult": 1}),
        client.post("/api/tables/R%23024/reserve", json={"adult": 2}),
        return_exceptions=True,
    )
    codes = sorted([r.status_code for r in results if not isinstance(r, Exception)])
    assert codes == [200, 409], f"Expected [200, 409], got {codes}"


# ── Datetime Contract (C-19, C-20) ────────────────────────────────────────


async def test_datetime_fields_have_utc_offset(client):
    """DT-01/02: All datetime fields carry UTC offset."""
    r = await client.post("/api/tables/R%23025/reserve", json={"adult": 1})
    assert r.status_code == 200
    body = r.json()
    for field in ["waiting_start_time", "reservation_time", "created_at", "updated_at"]:
        val = body.get(field)
        if val:
            assert ISO_UTC_RE.search(val), f"{field} missing UTC offset: {val}"


async def test_reservation_time_is_iso_not_formatted(client):
    """DT-03 (C-20): reservation_time is ISO instant, not 'H:MM AM'."""
    r = await client.post("/api/tables/R%23025/reserve", json={"adult": 1})
    body = r.json()
    rt = body["reservation_time"]
    # Must NOT be a pre-formatted display string
    assert "AM" not in rt and "PM" not in rt, f"reservation_time is pre-formatted: {rt}"
    # Must be a valid ISO-8601 string
    assert "T" in rt, f"reservation_time doesn't look like ISO: {rt}"
