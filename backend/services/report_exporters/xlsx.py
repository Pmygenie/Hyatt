"""XLSX exporters — Flutter visual parity (doc 08 §2.6).

- Orange Room cell (`#FF6600`) in summary rows.
- Blank gap row between rooms.
- Indented session rows (`  Session N`).
- Column widths `[20, 15, 18, 18, 18]`.
"""
from __future__ import annotations

from io import BytesIO
from typing import Any

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill

from utils.fmt_time import fmt_clock, fmt_time
from core.tz import to_ist
from datetime import datetime

ORANGE = "FF6600"
HEADER_FILL = PatternFill("solid", fgColor="F3F4F6")


def _parse_iso(s: str) -> datetime:
    """Robust ISO-string parse (handles +05:30 offset)."""
    return datetime.fromisoformat(s)


def write_current_date(buf: BytesIO, report: dict[str, Any]) -> None:
    wb = Workbook()
    ws = wb.active
    ws.title = "Current Date Report"

    # Column widths
    widths = [20, 15, 18, 18, 18]
    for i, w in enumerate(widths, start=1):
        ws.column_dimensions[chr(64 + i)].width = w

    # Header row
    headers = ["Room", "Sessions", "Average Time", "Max Time", "Min Time"]
    ws.append(headers)
    for c in range(1, 6):
        cell = ws.cell(row=1, column=c)
        cell.font = Font(bold=True)
        cell.fill = HEADER_FILL

    for room in report["rooms"]:
        ws.append([""] * 5)  # blank gap
        summary_row = [
            room["code"],
            room["n"],
            fmt_time(room["avg_seconds"]),
            fmt_time(room["max_seconds"]),
            fmt_time(room["min_seconds"]),
        ]
        ws.append(summary_row)
        cur_row = ws.max_row
        ws.cell(row=cur_row, column=1).font = Font(color=ORANGE, bold=True)
        for i, s in enumerate(room["sessions"], 1):
            ts = _parse_iso(s["timestamp_ist"])
            ws.append([
                f"  Session {i}",
                fmt_clock(ts),
                fmt_time(s["seconds"]),
                "",
                "",
            ])

    # Summary band
    ws.append([""] * 5)
    ws.append(["", "Day Avg", "Day Max", "Day Min", ""])
    ws.append([
        "",
        fmt_time(report["summary"]["avg_seconds"]),
        fmt_time(report["summary"]["max_seconds"]),
        fmt_time(report["summary"]["min_seconds"]),
        "",
    ])

    wb.save(buf)


def write_day_wise(buf: BytesIO, report: dict[str, Any]) -> None:
    wb = Workbook()
    ws = wb.active
    ws.title = "Day Wise Report"

    widths = [14, 10, 12, 14, 14, 14]
    for i, w in enumerate(widths, start=1):
        ws.column_dimensions[chr(64 + i)].width = w

    headers = ["Date", "Rooms", "Sessions", "Average Time", "Max Time", "Min Time"]
    ws.append(headers)
    for c in range(1, 7):
        cell = ws.cell(row=1, column=c)
        cell.font = Font(bold=True)
        cell.fill = HEADER_FILL

    for day in report["days"]:
        ws.append([
            day["date"],
            day["rooms"],
            day["sessions"],
            fmt_time(day["avg_seconds"]),
            fmt_time(day["max_seconds"]),
            fmt_time(day["min_seconds"]),
        ])

    # Footer summary
    ws.append([""] * 6)
    ws.append([
        "TOTAL",
        report["summary"]["total_rooms"],
        report["summary"]["total_sessions"],
        fmt_time(report["summary"]["avg_seconds"]),
        fmt_time(report["summary"]["max_seconds"]),
        fmt_time(report["summary"]["min_seconds"]),
    ])
    cur_row = ws.max_row
    for c in range(1, 7):
        ws.cell(row=cur_row, column=c).font = Font(bold=True)

    wb.save(buf)
