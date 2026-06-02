"""`fmt_time(seconds)` — duration → human-readable string.

Per Flutter parity (doc 08 §2.6): `"Xh Ym Zs"` if ≥ 1 hour,
`"Ym Zs"` if ≥ 1 minute, else `"Zs"`.
"""
from __future__ import annotations


def fmt_time(seconds: int) -> str:
    """Format a duration in seconds as `Xh Ym Zs` / `Ym Zs` / `Zs`."""
    seconds = max(0, int(seconds))
    h, rem = divmod(seconds, 3600)
    m, s = divmod(rem, 60)
    if h > 0:
        return f"{h}h {m}m {s}s"
    if m > 0:
        return f"{m}m {s}s"
    return f"{s}s"


def fmt_clock(dt) -> str:
    """Format a datetime as `H:MM AM/PM` (12-hour clock, no leading zero)."""
    return dt.strftime("%I:%M %p").lstrip("0")
