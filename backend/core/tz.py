"""Timezone helpers — Asia/Kolkata report boundaries.

Per C-26 (CR-0015 / Δ-14), all report endpoints interpret picker dates
as IST calendar days and convert to UTC instants for Mongo queries.
"""
from __future__ import annotations

from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

IST = ZoneInfo("Asia/Kolkata")


def ist_day_bounds(d: date) -> tuple[datetime, datetime]:
    """Return UTC `[start, end]` instants for the IST calendar day `d`.

    - `start` = IST 00:00:00 of `d`, in UTC.
    - `end`   = IST 23:59:59.999999 of `d`, in UTC.

    Both are tz-aware UTC datetimes suitable for Mongo `$gte`/`$lte`.
    """
    start_ist = datetime.combine(d, time.min, tzinfo=IST)
    end_ist = datetime.combine(d, time.max, tzinfo=IST)
    return start_ist.astimezone(timezone.utc), end_ist.astimezone(timezone.utc)


def to_ist(dt: datetime) -> datetime:
    """Convert a UTC datetime to IST. Naive datetimes are assumed UTC."""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(IST)


def ist_date_str(dt: datetime) -> str:
    """Return `YYYY-MM-DD` for the IST calendar date of `dt`."""
    return to_ist(dt).date().isoformat()


def iter_dates(from_d: date, to_d: date):
    """Yield each date in `[from_d, to_d]` inclusive."""
    cur = from_d
    while cur <= to_d:
        yield cur
        cur = cur + timedelta(days=1)
