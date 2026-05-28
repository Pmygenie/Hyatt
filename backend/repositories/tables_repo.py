"""`tables` collection repository.

Thin async wrapper over Motor with no business logic. Mutators / state
transitions land in `services/tables_service.py` during Phase D.
"""
from __future__ import annotations

from typing import Optional

from motor.motor_asyncio import AsyncIOMotorDatabase

from core.db import get_db
from models.tables import TableDoc

COLLECTION = "tables"


class TablesRepository:
    def __init__(self, db: Optional[AsyncIOMotorDatabase] = None) -> None:
        self.db = db if db is not None else get_db()
        self.col = self.db[COLLECTION]

    async def count(self) -> int:
        return await self.col.count_documents({})

    async def get_by_code(self, code: str) -> Optional[TableDoc]:
        doc = await self.col.find_one({"code": code})
        return TableDoc.from_mongo(doc) if doc else None

    async def list_all(self) -> list[TableDoc]:
        cursor = self.col.find({}).sort([("sort_order", 1), ("code", 1)])
        return [TableDoc.from_mongo(d) async for d in cursor]

    async def upsert_by_code(self, doc: TableDoc) -> TableDoc:
        """Insert if absent, update only fields explicitly set.

        Used by the seed script and by future dynamic-table creation.
        """
        payload = doc.to_mongo()
        # Drop None _id so Mongo assigns one on first insert.
        payload.pop("_id", None)
        await self.col.update_one(
            {"code": doc.code},
            {"$setOnInsert": payload},
            upsert=True,
        )
        saved = await self.col.find_one({"code": doc.code})
        return TableDoc.from_mongo(saved)
