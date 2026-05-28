"""Time helpers — UTC-aware throughout (never use datetime.utcnow())."""
from __future__ import annotations

from datetime import datetime, timezone


def now_utc() -> datetime:
    """Current time as a timezone-aware UTC datetime."""
    return datetime.now(timezone.utc)
