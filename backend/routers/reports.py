"""Reports router — JSON queries + streamed file exports.

Phase I (CR-0015 / Δ-14). Contracts locked in discovery §7.
CR-0021 (Δ-20): added `type` query param (`waiting` | `occupied` | `all`)
to JSON + export endpoints. Defaults to `"waiting"` so the UI no longer
mixes occupied-dwell sessions into the customer-wait aggregate.
"""
from __future__ import annotations

import io
from datetime import date, datetime
from typing import Literal

from fastapi import APIRouter, HTTPException, Query
from fastapi.responses import StreamingResponse

from services.reports_service import ReportsService
from services.report_exporters import xlsx as xlsx_writer
from services.report_exporters import csv_ as csv_writer
from services.report_exporters import pdf as pdf_writer

router = APIRouter(prefix="/reports", tags=["reports"])

# CR-0021 (Δ-20): shared FastAPI Query alias for the `type` filter so the
# JSON and export endpoints stay in lock-step.
TypeFilterParam = Literal["waiting", "occupied", "all"]


def _parse_date(s: str) -> date:
    """Strict YYYY-MM-DD parsing."""
    try:
        return datetime.strptime(s, "%Y-%m-%d").date()
    except (ValueError, TypeError) as e:
        raise HTTPException(
            status_code=422,
            detail={"error": "validation_error",
                    "detail": f"Invalid date '{s}'. Expected YYYY-MM-DD."},
        ) from e


def _normalize_range(from_s: str, to_s: str) -> tuple[date, date]:
    f, t = _parse_date(from_s), _parse_date(to_s)
    if f > t:
        f, t = t, f
    return f, t


def _filename(scope: str, from_d: date, to_d: date, ext: str) -> str:
    if from_d == to_d:
        return f"Report_{scope}_{from_d.isoformat()}.{ext}"
    return f"Report_{scope}_{from_d.isoformat()}_to_{to_d.isoformat()}.{ext}"


# ── JSON endpoints ────────────────────────────────────────────────────────


@router.get("/current-date")
async def current_date(
    from_: str = Query(..., alias="from"),
    to_: str = Query(..., alias="to"),
    type_: TypeFilterParam = Query("waiting", alias="type"),
):
    f, t = _normalize_range(from_, to_)
    svc = ReportsService()
    return await svc.current_date_report(f, t, type_)


@router.get("/day-wise")
async def day_wise(
    from_: str = Query(..., alias="from"),
    to_: str = Query(..., alias="to"),
    type_: TypeFilterParam = Query("waiting", alias="type"),
):
    f, t = _normalize_range(from_, to_)
    svc = ReportsService()
    return await svc.day_wise_report(f, t, type_)


# ── Export endpoints ──────────────────────────────────────────────────────


_FORMATS: dict[str, tuple[str, str]] = {
    "xlsx": (
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        "xlsx",
    ),
    "csv": ("text/csv; charset=utf-8", "csv"),
    "pdf": ("application/pdf", "pdf"),
}


def _build(report: dict, fmt: str, scope: str) -> bytes:
    buf = io.BytesIO()
    writer = {
        "xlsx": xlsx_writer,
        "csv": csv_writer,
        "pdf": pdf_writer,
    }[fmt]
    if scope == "CurrentDate":
        writer.write_current_date(buf, report)
    else:
        writer.write_day_wise(buf, report)
    buf.seek(0)
    return buf.read()


@router.get("/current-date/export")
async def export_current_date(
    from_: str = Query(..., alias="from"),
    to_: str = Query(..., alias="to"),
    format: Literal["xlsx", "csv", "pdf"] = Query("xlsx"),
    type_: TypeFilterParam = Query("waiting", alias="type"),
):
    f, t = _normalize_range(from_, to_)
    svc = ReportsService()
    report = await svc.current_date_report(f, t, type_)
    media_type, ext = _FORMATS[format]
    data = _build(report, format, "CurrentDate")
    return StreamingResponse(
        io.BytesIO(data),
        media_type=media_type,
        headers={
            "Content-Disposition": f'attachment; filename="{_filename("CurrentDate", f, t, ext)}"'
        },
    )


@router.get("/day-wise/export")
async def export_day_wise(
    from_: str = Query(..., alias="from"),
    to_: str = Query(..., alias="to"),
    format: Literal["xlsx", "csv", "pdf"] = Query("xlsx"),
    type_: TypeFilterParam = Query("waiting", alias="type"),
):
    f, t = _normalize_range(from_, to_)
    svc = ReportsService()
    report = await svc.day_wise_report(f, t, type_)
    media_type, ext = _FORMATS[format]
    data = _build(report, format, "DayWise")
    return StreamingResponse(
        io.BytesIO(data),
        media_type=media_type,
        headers={
            "Content-Disposition": f'attachment; filename="{_filename("DayWise", f, t, ext)}"'
        },
    )
