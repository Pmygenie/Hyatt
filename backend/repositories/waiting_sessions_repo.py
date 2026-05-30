"""`waiting_sessions` collection repository (append-only)."""
from __future__ import annotations

from datetime import datetime
from typing import Optional

from motor.motor_asyncio import AsyncIOMotorDatabase

from core.db import get_db
from models.waiting_sessions import WaitingSessionDoc

COLLECTION = "waiting_sessions"


class WaitingSessionsRepository:
    def __init__(self, db: Optional[AsyncIOMotorDatabase] = None) -> None:
        self.db = db if db is not None else get_db()
        self.col = self.db[COLLECTION]

    async def count(self) -> int:
        return await self.col.count_documents({})

    async def insert(self, doc: WaitingSessionDoc) -> WaitingSessionDoc:
        payload = doc.to_mongo()
        payload.pop("_id", None)
        result = await self.col.insert_one(payload)
        payload["_id"] = result.inserted_id
        return WaitingSessionDoc.from_mongo(payload)

    async def find_between(
        self,
        from_dt: datetime,
        to_dt: datetime,
        *,
        table_code: Optional[str] = None,
    ) -> list[WaitingSessionDoc]:
        query: dict = {"timestamp": {"$gte": from_dt, "$lte": to_dt}}
        if table_code is not None:
            query["table_code"] = table_code
        cursor = self.col.find(query).sort("timestamp", 1)
        return [WaitingSessionDoc.from_mongo(d) async for d in cursor]
