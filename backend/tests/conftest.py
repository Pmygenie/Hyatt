"""Phase J — pytest configuration & shared fixtures.

Upgraded from Phase C conftest. Uses an isolated test DB (`_test` suffix)
and provides fixtures for seeding tables, app state, and an httpx
AsyncClient bound to the FastAPI `app`.
"""
from __future__ import annotations

import os
from pathlib import Path

import pytest
import pytest_asyncio
from dotenv import load_dotenv

# Load env BEFORE importing anything that reads MONGO_URL at import time.
ROOT_DIR = Path(__file__).resolve().parent.parent
load_dotenv(ROOT_DIR / ".env")

# Force tests onto an isolated DB.
_BASE_DB = os.environ.get("DB_NAME", "test_database")
os.environ["DB_NAME"] = f"{_BASE_DB}_phase_j_tests"

from motor.motor_asyncio import AsyncIOMotorClient  # noqa: E402


@pytest.fixture(scope="session")
def event_loop_policy():
    import asyncio
    return asyncio.DefaultEventLoopPolicy()


@pytest_asyncio.fixture
async def db():
    """Yield a fresh Motor handle bound to the test DB; drop it after."""
    client = AsyncIOMotorClient(os.environ["MONGO_URL"])
    db_handle = client[os.environ["DB_NAME"]]
    yield db_handle
    await client.drop_database(db_handle.name)
    # Don't close client here — it disrupts connection pool for other fixtures


@pytest_asyncio.fixture
async def seeded_db(db):
    """A test DB with the Phase C seed already applied."""
    from scripts.seed_v1 import (
        APP_STATE_VALIDATOR,
        TABLES_VALIDATOR,
        WAITING_SESSIONS_VALIDATOR,
        _ensure_collection,
        _ensure_indexes,
        _seed_app_state,
        _seed_tables,
    )

    await _ensure_collection(db, "tables", TABLES_VALIDATOR)
    await _ensure_collection(db, "waiting_sessions", WAITING_SESSIONS_VALIDATOR)
    await _ensure_collection(db, "app_state", APP_STATE_VALIDATOR)
    await _ensure_indexes(db)
    await _seed_tables(db)
    await _seed_app_state(db)
    return db


@pytest_asyncio.fixture
async def client(seeded_db):
    """An httpx AsyncClient bound to the FastAPI app using the seeded test DB.

    We patch core.db._db so all endpoints (via get_db()) hit the
    seeded_db instead of the default dev DB.
    """
    import httpx
    import core.db as db_module
    from server import app

    # Patch the private _db and _client used by get_db() / get_client()
    test_client_motor = AsyncIOMotorClient(os.environ["MONGO_URL"])
    test_db = test_client_motor[os.environ["DB_NAME"]]
    original_db = db_module._db
    original_client = db_module._client
    db_module._db = test_db
    db_module._client = test_client_motor

    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app),
        base_url="http://test",
    ) as c:
        yield c

    # Restore original
    db_module._db = original_db
    db_module._client = original_client
    # Don't close test_client_motor — avoids pool disruption across fixtures


async def _set_table_status(db, code: str, status: str, **extra):
    """Helper to force a table into a specific status for testing."""
    from datetime import datetime, timezone
    now = datetime.now(timezone.utc)

    updates = {"status": status, "updated_at": now}

    if status == "reserved":
        updates.setdefault("waiting_start_time", now)
        updates.setdefault("reservation_time", now)
        updates.setdefault("adult", extra.get("adult", 2))
        updates.setdefault("children", extra.get("children", 0))
        updates.setdefault("guests", updates["adult"] + updates["children"])
    elif status == "occupied":
        updates.setdefault("occupied_time", now)
        updates.setdefault("adult", extra.get("adult", 2))
        updates.setdefault("children", extra.get("children", 0))
        updates.setdefault("guests", updates["adult"] + updates["children"])
        updates.setdefault("items", 0)
        updates.setdefault("bill_amount", "₹0")

    updates.update(extra)
    await db.tables.update_one({"code": code}, {"$set": updates})


@pytest_asyncio.fixture
async def set_status(seeded_db):
    """Fixture providing a helper to set any table to a given status."""
    async def _helper(code: str, status: str, **extra):
        await _set_table_status(seeded_db, code, status, **extra)
    return _helper
