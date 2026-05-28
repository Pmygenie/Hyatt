"""`waiting_sessions` collection model.

Append-only ledger of timed events. See /app/docs/04_data_models.md §3.2.
"""
from __future__ import annotations

from datetime import datetime
from typing import Optional

from pydantic import Field

from models.base import BaseDocument, utc_now_factory
from models.enums import LocationType, WaitingSessionType


class WaitingSessionDoc(BaseDocument):
    table_code: str = Field(..., description="The owning table's `code`.")
    seconds: int = Field(..., ge=1, description="Duration in whole seconds (> 0).")
    timestamp: datetime = Field(..., description="When the session ENDED (UTC).")
    type: WaitingSessionType = WaitingSessionType.waiting

    # Optional context snapshotted at session end.
    adult: Optional[int] = Field(default=None, ge=0)
    children: Optional[int] = Field(default=None, ge=0)
    location_type: Optional[LocationType] = None
    comments: Optional[str] = Field(default=None, max_length=1024)

    created_at: datetime = Field(default_factory=utc_now_factory)
