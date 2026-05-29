"""Pydantic base classes and shared helpers.

Implements the **MongoDB adherence** rules from the platform spec:
- `PyObjectId` (`BeforeValidator`) coerces ObjectId → str.
- `BaseDocument` exposes `_id` as `id: str` plus `to_mongo()` / `from_mongo()`.
- All datetime fields are timezone-aware UTC (see `core.time.now_utc`).
"""
from __future__ import annotations

from datetime import datetime
from typing import Annotated, Any, ClassVar, Optional

from bson import ObjectId
from pydantic import BaseModel, BeforeValidator, ConfigDict, Field

from core.time import now_utc


def _coerce_objectid_to_str(v: Any) -> Any:
    if isinstance(v, ObjectId):
        return str(v)
    return v


PyObjectId = Annotated[str, BeforeValidator(_coerce_objectid_to_str)]


class BaseDocument(BaseModel):
    """Common base for all Mongo documents.

    - `id` is the document's `_id` exposed as a string.
    - `from_mongo(doc)` builds a model from a raw Mongo dict.
    - `to_mongo()` serialises back to dict suitable for `insert_one`/`update_one`.
    """

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True,
        use_enum_values=True,
    )

    id: Optional[PyObjectId] = Field(default=None, alias="_id")

    # Subclasses may override this to use a fixed-string _id (e.g. AppState).
    _id_is_objectid: ClassVar[bool] = True

    @classmethod
    def from_mongo(cls, doc: Optional[dict]) -> Optional["BaseDocument"]:
        if doc is None:
            return None
        return cls.model_validate(doc)

    def to_mongo(self) -> dict:
        """Serialise to a Mongo-ready dict.

        Strategy:
        - Always emit by alias (`_id` rather than `id`).
        - Drop a `None` `_id` so MongoDB auto-assigns an ObjectId.
        - For documents whose `_id` is a fixed string (e.g. `"global"`),
          subclasses set `_id_is_objectid = False` and we keep the value.
        """
        d = self.model_dump(by_alias=True, exclude_none=False)
        if d.get("_id") is None:
            d.pop("_id", None)
        return d


def utc_now_factory() -> datetime:
    """Factory for default-value timestamps. Always UTC."""
    return now_utc()
