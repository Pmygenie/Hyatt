"""PDF exporters — A4 portrait via reportlab (doc 08 §2.8)."""
from __future__ import annotations

from io import BytesIO
from typing import Any

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import mm
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak,
)

from utils.fmt_time import fmt_time


def _styles():
    s = getSampleStyleSheet()
    s.add(ParagraphStyle(name="ReportTitle", fontSize=16, leading=20, spaceAfter=10, alignment=0))
    s.add(ParagraphStyle(name="ReportSub", fontSize=10, leading=14, textColor=colors.grey, spaceAfter=12))
    return s


def write_current_date(buf: BytesIO, report: dict[str, Any]) -> None:
    doc = SimpleDocTemplate(buf, pagesize=A4,
                            leftMargin=15 * mm, rightMargin=15 * mm,
                            topMargin=15 * mm, bottomMargin=15 * mm)
    styles = _styles()
    elements = [
        Paragraph("Waiting Time Report", styles["ReportTitle"]),
        Paragraph(f'From {report["from"]} to {report["to"]}', styles["ReportSub"]),
    ]

    # Summary band
    summary = report["summary"]
    summary_data = [
        ["Total Rooms", "Total Sessions", "Avg Time", "Max Time", "Min Time"],
        [
            str(summary["total_rooms"]),
            str(summary["total_sessions"]),
            fmt_time(summary["avg_seconds"]),
            fmt_time(summary["max_seconds"]),
            fmt_time(summary["min_seconds"]),
        ],
    ]
    summary_table = Table(summary_data, hAlign="LEFT")
    summary_table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#F3F4F6")),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("TEXTCOLOR", (2, 1), (2, 1), colors.HexColor("#16A34A")),
        ("TEXTCOLOR", (3, 1), (3, 1), colors.HexColor("#DC2626")),
        ("TEXTCOLOR", (4, 1), (4, 1), colors.HexColor("#7C3AED")),
        ("FONTNAME", (0, 1), (-1, 1), "Helvetica-Bold"),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#E5E7EB")),
        ("LEFTPADDING", (0, 0), (-1, -1), 8),
        ("RIGHTPADDING", (0, 0), (-1, -1), 8),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
    ]))
    elements.append(summary_table)
    elements.append(Spacer(1, 10))

    # Per-room table
    data = [["Room", "Sessions", "Avg", "Max", "Min"]]
    for room in report["rooms"]:
        data.append([
            room["code"], str(room["n"]),
            fmt_time(room["avg_seconds"]),
            fmt_time(room["max_seconds"]),
            fmt_time(room["min_seconds"]),
        ])
    t = Table(data, hAlign="LEFT", repeatRows=1)
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#F3F4F6")),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("TEXTCOLOR", (0, 1), (0, -1), colors.HexColor("#F97316")),
        ("FONTNAME", (0, 1), (0, -1), "Helvetica-Bold"),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#E5E7EB")),
        ("LEFTPADDING", (0, 0), (-1, -1), 8),
        ("RIGHTPADDING", (0, 0), (-1, -1), 8),
        ("TOPPADDING", (0, 0), (-1, -1), 5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
    ]))
    elements.append(t)

    doc.build(elements)


def write_day_wise(buf: BytesIO, report: dict[str, Any]) -> None:
    doc = SimpleDocTemplate(buf, pagesize=A4,
                            leftMargin=15 * mm, rightMargin=15 * mm,
                            topMargin=15 * mm, bottomMargin=15 * mm)
    styles = _styles()
    elements = [
        Paragraph("Day-Wise Waiting Time Report", styles["ReportTitle"]),
        Paragraph(f'From {report["from"]} to {report["to"]}', styles["ReportSub"]),
    ]
    data = [["Date", "Rooms", "Sessions", "Avg", "Max", "Min"]]
    for day in report["days"]:
        data.append([
            day["date"], str(day["rooms"]), str(day["sessions"]),
            fmt_time(day["avg_seconds"]),
            fmt_time(day["max_seconds"]),
            fmt_time(day["min_seconds"]),
        ])
    t = Table(data, hAlign="LEFT", repeatRows=1)
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#F3F4F6")),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("TEXTCOLOR", (3, 1), (3, -1), colors.HexColor("#16A34A")),
        ("TEXTCOLOR", (4, 1), (4, -1), colors.HexColor("#DC2626")),
        ("TEXTCOLOR", (5, 1), (5, -1), colors.HexColor("#7C3AED")),
        ("FONTNAME", (3, 1), (5, -1), "Helvetica-Bold"),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#E5E7EB")),
        ("LEFTPADDING", (0, 0), (-1, -1), 8),
        ("RIGHTPADDING", (0, 0), (-1, -1), 8),
        ("TOPPADDING", (0, 0), (-1, -1), 5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
    ]))
    elements.append(t)
    doc.build(elements)
