"""CSV exporters — flat single-file layout (doc 08 §2.7)."""
from __future__ import annotations

import csv
import io
from typing import Any
from datetime import datetime

from utils.fmt_time import fmt_clock, fmt_time


def _parse_iso(s: str) -> datetime:
    return datetime.fromisoformat(s)


def write_current_date(buf: io.BytesIO, report: dict[str, Any]) -> None:
    text = io.StringIO()
    w = csv.writer(text)
    w.writerow([
        "Room", "Sessions", "Average Time", "Max Time", "Min Time",
        "Session #", "Session Time", "Session Duration",
    ])
    for room in report["rooms"]:
        w.writerow([
            room["code"], room["n"],
            fmt_time(room["avg_seconds"]),
            fmt_time(room["max_seconds"]),
            fmt_time(room["min_seconds"]),
            "", "", "",
        ])
        for i, s in enumerate(room["sessions"], 1):
            ts = _parse_iso(s["timestamp_ist"])
            w.writerow([
                room["code"], "", "", "", "",
                i, fmt_clock(ts), fmt_time(s["seconds"]),
            ])
    buf.write(text.getvalue().encode("utf-8-sig"))


def write_day_wise(buf: io.BytesIO, report: dict[str, Any]) -> None:
    text = io.StringIO()
    w = csv.writer(text)
    w.writerow(["Date", "Rooms", "Sessions", "Average Time", "Max Time", "Min Time"])
    for day in report["days"]:
        w.writerow([
            day["date"], day["rooms"], day["sessions"],
            fmt_time(day["avg_seconds"]),
            fmt_time(day["max_seconds"]),
            fmt_time(day["min_seconds"]),
        ])
    buf.write(text.getvalue().encode("utf-8-sig"))
