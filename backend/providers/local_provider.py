"""LocalProvider — MongoDB-direct implementation of TableProvider.

Used when table_source == "local" (Phase D default).
MongoDB is the source of truth. No external sync.
"""
from __future__ import annotations

import re
from typing import Any, Optional

from motor.motor_asyncio import AsyncIOMotorDatabase
from pymongo import ReturnDocument

from core.db import get_db
from core.time import now_utc
from models.tables import TableDoc
from providers.base import TableFilters


class LocalProvider:
    """Implements TableProvider protocol via direct MongoDB access."""

    def __init__(self, db: Optional[AsyncIOMotorDatabase] = None) -> None:
        self.db = db if db is not None else get_db()
        self.col = self.db["tables"]

    async def get_all(self, filters: TableFilters | None = None) -> list[TableDoc]:
        query: dict[str, Any] = {}
        if filters:
            if filters.status:
                query["status"] = filters.status
            if filters.category:
                query["categories"] = filters.category
            if filters.is_dynamic is not None:
                query["is_dynamic"] = filters.is_dynamic
            if filters.code_contains:
                escaped = re.escape(filters.code_contains)
                query["code"] = {"$regex": escaped, "$options": "i"}

        cursor = self.col.find(query).sort([("sort_order", 1), ("code", 1)])
        return [TableDoc.from_mongo(d) async for d in cursor]

    async def get_by_code(self, code: str) -> TableDoc | None:
        doc = await self.col.find_one({"code": code})
        return TableDoc.from_mongo(doc) if doc else None

    async def create(self, data: dict[str, Any]) -> TableDoc:
        data.pop("_id", None)
        result = await self.col.insert_one(data)
        saved = await self.col.find_one({"_id": result.inserted_id})
        return TableDoc.from_mongo(saved)

    async def update_status(
        self,
        code: str,
        updates: dict[str, Any],
        expected_version: int,
        required_status: list[str] | None = None,
    ) -> TableDoc | None:
        """Atomic update with optimistic concurrency control.

        Returns the updated doc, or None if the version/code/status didn't match.
        """
        updates["updated_at"] = now_utc()
        query: dict[str, Any] = {"code": code, "version": expected_version}
        if required_status:
            query["status"] = {"$in": required_status}
        result = await self.col.find_one_and_update(
            query,
            {"$set": updates, "$inc": {"version": 1}},
            return_document=ReturnDocument.AFTER,
        )
        return TableDoc.from_mongo(result) if result else None

    async def delete(self, code: str) -> bool:
        result = await self.col.delete_one({"code": code})
        return result.deleted_count > 0

    async def delete_dynamic_tables(self) -> int:
        result = await self.col.delete_many({"is_dynamic": True})
        return result.deleted_count

    async def reset_all_tables(self) -> int:
        """Reset all non-dynamic tables to available with all fields nulled."""
        now = now_utc()
        result = await self.col.update_many(
            {"is_dynamic": False},
            {
                "$set": {
                    "status": "available",
                    "guests": None,
                    "adult": None,
                    "children": None,
                    "items": None,
                    "table_number": None,
                    "location_type": None,
                    "comments": None,
                    "bill_amount": None,
                    "reservation_time": None,
                    "waiting_start_time": None,
                    "occupied_time": None,
                    "categories": [],
                    "updated_at": now,
                },
                "$inc": {"version": 1},
            },
        )
        return result.modified_count

    async def bulk_update_categories(
        self, codes: list[str], category: str, add: bool
    ) -> tuple[int, int]:
        """Add or remove a category from multiple tables. Returns (matched, modified)."""
        if add:
            op = {"$addToSet": {"categories": category}}
        else:
            op = {"$pull": {"categories": category}}

        result = await self.col.update_many(
            {"code": {"$in": codes}},
            op,
        )
        return result.matched_count, result.modified_count

    async def count_by_code_prefix(self, prefix: str) -> int:
        """Count tables whose code starts with the given prefix."""
        escaped = re.escape(prefix)
        return await self.col.count_documents({"code": {"$regex": f"^{escaped}"}})
