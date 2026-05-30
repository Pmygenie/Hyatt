"""`tables` collection model.

See /app/docs/04_data_models.md §3.1 and /app/docs/14_mongodb_schema.md §2.
"""
from __future__ import annotations

from datetime import datetime, timezone
from typing import Optional

from pydantic import Field, field_validator

from models.base import BaseDocument, utc_now_factory
from models.enums import Category, LocationType, TableStatus


class TableDoc(BaseDocument):
    """A restaurant table — either a fixed regular table or a dynamic NR table.

    Field semantics are documented field-by-field in
    /app/docs/03_table_state_machine.md §4.
    """

    # ── Identity ───────────────────────────────────────────────────────────
    code: str = Field(..., description="Human-facing code, e.g. 'R#012' or 'WC-1'.")
    is_dynamic: bool = False
    section: Optional[int] = Field(default=None, ge=0, le=4)
    sort_order: Optional[int] = Field(default=None, ge=0)

    # ── Status & concurrency ───────────────────────────────────────────────
    status: TableStatus = TableStatus.available
    version: int = 0

    # ── Guest payload ──────────────────────────────────────────────────────
    guests: Optional[int] = Field(default=None)
    adult: Optional[int] = Field(default=None)
    children: Optional[int] = Field(default=None)
    items: Optional[int] = Field(default=None)
    table_number: Optional[str] = Field(default=None, max_length=64)
    location_type: Optional[LocationType] = None
    comments: Optional[str] = Field(default=None, max_length=1024)
    bill_amount: Optional[str] = Field(default=None, max_length=32)

    # ── Categories ─────────────────────────────────────────────────────────
    categories: list[Category] = Field(default_factory=list)

    # ── Timing (server-authoritative; display strings derived client-side) ─
    # CR-0013 (Δ-12): reservation_time is an ISO instant, NOT a pre-formatted
    # "H:MM AM" string. Client derives the display string in the viewer's
    # local timezone. See C-19, C-20.
    reservation_time: Optional[datetime] = None
    waiting_start_time: Optional[datetime] = None
    occupied_time: Optional[datetime] = None

    # ── Bookkeeping ────────────────────────────────────────────────────────
    created_at: datetime = Field(default_factory=utc_now_factory)
    updated_at: datetime = Field(default_factory=utc_now_factory)

    @field_validator("categories")
    @classmethod
    def _dedupe_categories(cls, v: list[Category]) -> list[Category]:
        # Preserve order; drop duplicates.
        seen: set[str] = set()
        out: list[Category] = []
        for c in v:
            key = c.value if hasattr(c, "value") else str(c)
            if key not in seen:
                seen.add(key)
                out.append(c)
        return out

    @field_validator(
        "reservation_time",
        "waiting_start_time",
        "occupied_time",
        "created_at",
        "updated_at",
        mode="after",
    )
    @classmethod
    def _coerce_naive_to_utc(cls, v: Optional[datetime]) -> Optional[datetime]:
        """CR-0013 (C-19): MongoDB returns naive datetimes (BSON Date has no
        tz). Re-attach `tzinfo=UTC` after parsing so Pydantic's default JSON
        serialiser emits `.isoformat()` with an explicit `+00:00` offset.

        Without this, JavaScript `new Date("2026-05-30T08:46:09")` parses
        the string as **local time** and introduces a phantom delta of
        exactly the viewer's TZ offset (e.g. 5h30m = 330 Min for IST).
        """
        if v is None:
            return v
        if v.tzinfo is None:
            return v.replace(tzinfo=timezone.utc)
        return v

