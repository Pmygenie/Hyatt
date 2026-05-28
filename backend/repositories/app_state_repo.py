"""`app_state` singleton repository."""
from __future__ import annotations

from typing import Optional

from motor.motor_asyncio import AsyncIOMotorDatabase

from core.db import get_db
from core.time import now_utc
from models.app_state import AppStateDoc

COLLECTION = "app_state"


class AppStateRepository:
    def __init__(self, db: Optional[AsyncIOMotorDatabase] = None) -> None:
        self.db = db if db is not None else get_db()
        self.col = self.db[COLLECTION]

    async def get(self) -> AppStateDoc:
        """Return the singleton; create it with defaults if missing."""
        doc = await self.col.find_one({"_id": AppStateDoc.SINGLETON_ID})
        if doc is None:
            doc = await self.ensure_default()
        return AppStateDoc.from_mongo(doc)

    async def ensure_default(self) -> dict:
        """Idempotently create the singleton with default values."""
        default = AppStateDoc().to_mongo()
        # _id is "global" — never let Mongo auto-assign.
        await self.col.update_one(
            {"_id": AppStateDoc.SINGLETON_ID},
            {"$setOnInsert": default},
            upsert=True,
        )
        return await self.col.find_one({"_id": AppStateDoc.SINGLETON_ID})

    async def patch(self, **fields) -> AppStateDoc:
        """Partial update; bumps `updated_at`."""
        if not fields:
            return await self.get()
        fields["updated_at"] = now_utc()
        await self.col.update_one(
            {"_id": AppStateDoc.SINGLETON_ID},
            {"$set": fields},
            upsert=True,
        )
        return await self.get()
