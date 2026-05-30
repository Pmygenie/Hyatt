"""`app_state` collection — singleton document with `_id == "global"`.

See /app/docs/04_data_models.md §3.3 and /app/docs/14_mongodb_schema.md §4.
"""
from __future__ import annotations

from datetime import datetime
from typing import ClassVar

from pydantic import BaseModel, ConfigDict, Field

from models.base import utc_now_factory
from models.enums import Category


class AppStateDoc(BaseModel):
    """Singleton flags. `_id` is the fixed string `"global"`."""

    model_config = ConfigDict(populate_by_name=True, use_enum_values=True)

    SINGLETON_ID: ClassVar[str] = "global"

    id: str = Field(default="global", alias="_id")
    breakfast_started: bool = False
    selected_tables: list[str] = Field(default_factory=list)
    active_category_filters: list[Category] = Field(default_factory=list)
    updated_at: datetime = Field(default_factory=utc_now_factory)

    @classmethod
    def from_mongo(cls, doc: dict | None) -> "AppStateDoc | None":
        if doc is None:
            return None
        return cls.model_validate(doc)

    def to_mongo(self) -> dict:
        return self.model_dump(by_alias=True, exclude_none=False)
