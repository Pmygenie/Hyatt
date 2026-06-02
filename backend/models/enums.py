"""Domain enums.

Single source of truth for the categorical values used across collections.
Mirrors the Flutter enums (see /app/docs/04_data_models.md).
"""
from __future__ import annotations

from enum import Enum


class TableStatus(str, Enum):
    available = "available"
    reserved = "reserved"
    occupied = "occupied"


class LocationType(str, Enum):
    indoor = "indoor"
    outdoor = "outdoor"


class Category(str, Enum):
    """Pre-breakfast tags applied to tables. Order matches the Flutter UI dots."""

    vip = "vip"
    email = "email"
    complain = "complain"


class WaitingSessionType(str, Enum):
    """Discriminator on `waiting_sessions` — unifies the two Flutter key prefixes.

    - `waiting`  → reserved → occupied (the original `waiting_time_*` entries)
    - `occupied` → occupied → reserved / reassign (the legacy `waitingtime_*` entries)

    See /app/docs/04_data_models.md §3.2 and /app/docs/CHANGELOG.md IF-01.
    """

    waiting = "waiting"
    occupied = "occupied"
