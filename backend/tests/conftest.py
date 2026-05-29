"""pytest configuration & shared fixtures.

We use a **separate test database** suffixed with `_test` so tests never
touch the dev/prod DB. Each test gets a clean slate via the `clean_db`
fixture.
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
os.environ["DB_NAME"] = os.environ.get("DB_NAME", "test_database") + "_phase_c_tests"

from motor.motor_asyncio import AsyncIOMotorClient  # noqa: E402


@pytest.fixture(scope="session")
def event_loop_policy():
    """Default asyncio policy works fine for our tests."""
    import asyncio

    return asyncio.DefaultEventLoopPolicy()


@pytest_asyncio.fixture
async def db():
    """Yield a fresh Motor handle bound to the test DB; drop it after."""
    client = AsyncIOMotorClient(os.environ["MONGO_URL"])
    db_handle = client[os.environ["DB_NAME"]]
    yield db_handle
    await client.drop_database(db_handle.name)
    client.close()


@pytest_asyncio.fixture
async def seeded_db(db):
    """A test DB with the Phase C seed already applied."""
    # Inline seed (don't call scripts.seed_v1 because it reads global env).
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
