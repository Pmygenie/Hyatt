"""Time helpers — UTC-aware throughout (never use datetime.utcnow())."""
from __future__ import annotations

from datetime import datetime, timezone


def now_utc() -> datetime:
    """Current time as a timezone-aware UTC datetime."""
    return datetime.now(timezone.utc)


def ensure_utc(dt: datetime) -> datetime:
    """Ensure a datetime is timezone-aware UTC.

    MongoDB returns naive datetimes; this helper normalises them so
    arithmetic with now_utc() works without TypeError.
    """
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt
