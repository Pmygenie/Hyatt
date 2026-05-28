"""`tables` collection model.

See /app/docs/04_data_models.md §3.1 and /app/docs/14_mongodb_schema.md §2.
"""
from __future__ import annotations

from datetime import datetime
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
    guests: Optional[int] = Field(default=None, ge=0)
    adult: Optional[int] = Field(default=None, ge=0)
    children: Optional[int] = Field(default=None, ge=0)
    items: Optional[int] = Field(default=None, ge=0)
    table_number: Optional[str] = Field(default=None, max_length=64)
    location_type: Optional[LocationType] = None
    comments: Optional[str] = Field(default=None, max_length=1024)
    bill_amount: Optional[str] = Field(default=None, max_length=32)

    # ── Categories ─────────────────────────────────────────────────────────
    categories: list[Category] = Field(default_factory=list)

    # ── Timing (server-authoritative; display strings derived client-side) ─
    reservation_time: Optional[str] = Field(default=None, max_length=16)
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
