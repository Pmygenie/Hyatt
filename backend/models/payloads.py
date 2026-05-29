"""Request/response DTOs for the REST API.

Kept separate from the domain models to decouple HTTP concerns from
storage concerns.
"""
from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field

from models.enums import Category, LocationType


# ── Request payloads ──────────────────────────────────────────────────────


class ReservePayload(BaseModel):
    """Used by: reserve, reassign, reserve-from-occupied."""

    adult: Optional[int] = None
    children: Optional[int] = None
    table_number: Optional[str] = None
    location_type: Optional[LocationType] = None


class AssignPayload(ReservePayload):
    """Used by: assign (extends ReservePayload with comments)."""

    comments: Optional[str] = None


class ClosePayload(BaseModel):
    """Used by: close (comments REQUIRED)."""

    comments: str = Field(..., min_length=1)


class DynamicTablePayload(BaseModel):
    """Used by: POST /api/tables (add dynamic table — hostess operational flow)."""

    name: Optional[str] = None


class AdminTableCreatePayload(BaseModel):
    """Used by: POST /api/tables (admin create — permanent table).

    Distinguished from DynamicTablePayload by the presence of `code`.
    is_dynamic and categories are excluded — see design doc.
    """

    code: str = Field(..., min_length=1)
    section: Optional[int] = Field(default=None, ge=0, le=4)
    sort_order: Optional[int] = Field(default=None, ge=0)


class TableUpdatePayload(BaseModel):
    """Used by: PUT /api/tables/{code}. Metadata-only update.

    Only section and sort_order can be changed.
    status, version, is_dynamic, categories, guest fields, timing — cannot.
    """

    section: Optional[int] = Field(default=None, ge=0, le=4)
    sort_order: Optional[int] = Field(default=None, ge=0)


class BulkCategoryPayload(BaseModel):
    """Used by: POST /api/tables/categories/bulk."""

    codes: list[str]
    category: Category
    add: bool


class AppStatePatchPayload(BaseModel):
    """Used by: PATCH /api/app/state."""

    selected_tables: Optional[list[str]] = None
    active_category_filters: Optional[list[Category]] = None
