"""MongoDB client (Motor) wiring.

A single AsyncIOMotorClient is created at module import time and reused by
all repositories. The handle is exposed via `get_db()`.
"""
from __future__ import annotations

from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorDatabase

from .config import get_settings

_settings = get_settings()
_client: AsyncIOMotorClient = AsyncIOMotorClient(_settings.mongo_url)
_db: AsyncIOMotorDatabase = _client[_settings.db_name]


def get_db() -> AsyncIOMotorDatabase:
    """Return the application's Mongo database handle."""
    return _db


def get_client() -> AsyncIOMotorClient:
    """Return the underlying Motor client (e.g. for sessions/transactions)."""
    return _client


async def ping() -> bool:
    """Ping the Mongo server. Returns True on success; raises on failure."""
    await _client.admin.command("ping")
    return True
