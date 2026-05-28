"""Idempotent seed for Phase C.

Run with:
    cd /app/backend && python -m scripts.seed_v1

Effects:
    1. Creates/migrates the three collections (`tables`, `waiting_sessions`,
       `app_state`) with JSON-schema validators and the indexes documented
       in /app/docs/14_mongodb_schema.md.
    2. Upserts the 177 regular tables (R#001-025, R#104-138, R#203-241,
       R#301-341, R#403-439) — exact set extracted from the Flutter source.
    3. Ensures the singleton `app_state` document exists with defaults.
    4. Does NOT touch `waiting_sessions` (preserves any historical data).

Idempotent: rerunning the seed is a no-op for already-present documents.
"""
from __future__ import annotations

import asyncio
import logging
import os
import re
from pathlib import Path
from typing import Optional

from dotenv import load_dotenv

# Load env before importing core.db (which reads MONGO_URL at import time)
ROOT_DIR = Path(__file__).resolve().parent.parent
load_dotenv(ROOT_DIR / ".env")

from core.db import get_db  # noqa: E402
from core.time import now_utc  # noqa: E402
from models.app_state import AppStateDoc  # noqa: E402
from models.enums import TableStatus  # noqa: E402
from models.tables import TableDoc  # noqa: E402

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [seed] %(levelname)s %(message)s",
)
log = logging.getLogger("seed")


# ── Section configuration (mirrors lib/main.dart:1773-1783) ───────────────
SECTIONS: list[tuple[int, range]] = [
    (0, range(1, 26)),     # R#001 – R#025
    (1, range(104, 139)),  # R#104 – R#138
    (2, range(203, 242)),  # R#203 – R#241
    (3, range(301, 342)),  # R#301 – R#341
    (4, range(403, 440)),  # R#403 – R#439
]


def code_for(n: int) -> str:
    """Format a numeric room id as the canonical R#NNN code."""
    return f"R#{n:03d}"


def section_for_code(code: str) -> Optional[int]:
    digits = re.sub(r"[^0-9]", "", code)
    if not digits:
        return None
    n = int(digits)
    for idx, rng in SECTIONS:
        if n in rng:
            return idx
    return None


def regular_table_codes() -> list[str]:
    out: list[str] = []
    for _, rng in SECTIONS:
        out.extend(code_for(n) for n in rng)
    return out


# ── JSON-schema validators (per /app/docs/14_mongodb_schema.md) ───────────
TABLES_VALIDATOR = {
    "$jsonSchema": {
        "bsonType": "object",
        "required": [
            "code", "status", "is_dynamic", "version", "categories",
            "created_at", "updated_at",
        ],
        "properties": {
            "code":               {"bsonType": "string", "pattern": r"^[A-Za-z#0-9\-_ .]+$"},
            "is_dynamic":         {"bsonType": "bool"},
            "section":            {"bsonType": ["int", "null"], "minimum": 0, "maximum": 4},
            "sort_order":         {"bsonType": ["int", "null"], "minimum": 0},
            "status":             {"enum": ["available", "reserved", "occupied"]},
            "version":            {"bsonType": "int", "minimum": 0},
            "guests":             {"bsonType": ["int", "null"], "minimum": 0},
            "adult":              {"bsonType": ["int", "null"], "minimum": 0},
            "children":           {"bsonType": ["int", "null"], "minimum": 0},
            "items":              {"bsonType": ["int", "null"], "minimum": 0},
            "table_number":       {"bsonType": ["string", "null"], "maxLength": 64},
            "location_type":      {"enum": ["indoor", "outdoor", None]},
            "comments":           {"bsonType": ["string", "null"], "maxLength": 1024},
            "bill_amount":        {"bsonType": ["string", "null"], "maxLength": 32},
            "reservation_time":   {"bsonType": ["string", "null"], "maxLength": 16},
            "waiting_start_time": {"bsonType": ["date", "null"]},
            "occupied_time":      {"bsonType": ["date", "null"]},
            "categories": {
                "bsonType": "array",
                "items": {"enum": ["vip", "email", "complain"]},
                "uniqueItems": True,
            },
            "created_at": {"bsonType": "date"},
            "updated_at": {"bsonType": "date"},
        },
    }
}

WAITING_SESSIONS_VALIDATOR = {
    "$jsonSchema": {
        "bsonType": "object",
        "required": ["table_code", "seconds", "timestamp", "type", "created_at"],
        "properties": {
            "table_code":     {"bsonType": "string"},
            "seconds":        {"bsonType": "int", "minimum": 1},
            "timestamp":      {"bsonType": "date"},
            "type":           {"enum": ["waiting", "occupied"]},
            "adult":          {"bsonType": ["int", "null"]},
            "children":       {"bsonType": ["int", "null"]},
            "location_type":  {"enum": ["indoor", "outdoor", None]},
            "comments":       {"bsonType": ["string", "null"]},
            "created_at":     {"bsonType": "date"},
        },
    }
}

APP_STATE_VALIDATOR = {
    "$jsonSchema": {
        "bsonType": "object",
        "required": [
            "_id", "breakfast_started", "selected_tables",
            "active_category_filters", "updated_at",
        ],
        "properties": {
            "_id":                     {"bsonType": "string"},
            "breakfast_started":       {"bsonType": "bool"},
            "selected_tables":         {"bsonType": "array", "items": {"bsonType": "string"}},
            "active_category_filters": {
                "bsonType": "array",
                "items": {"enum": ["vip", "email", "complain"]},
            },
            "updated_at":              {"bsonType": "date"},
        },
    }
}


async def _ensure_collection(db, name: str, validator: dict) -> None:
    """Create the collection if missing and (re)apply the validator."""
    existing = await db.list_collection_names()
    if name in existing:
        # Apply / refresh the validator on the already-present collection.
        await db.command({
            "collMod": name,
            "validator": validator,
            "validationLevel": "moderate",
        })
        log.info("collection %s: validator refreshed", name)
    else:
        await db.create_collection(
            name,
            validator=validator,
            validationLevel="moderate",
        )
        log.info("collection %s: created", name)


async def _ensure_indexes(db) -> None:
    await db.tables.create_index("code", unique=True, name="code_unique")
    await db.tables.create_index([("status", 1), ("sort_order", 1)], name="status_sort")
    await db.tables.create_index("is_dynamic", name="is_dynamic")
    await db.tables.create_index("categories", name="categories_multikey")
    await db.waiting_sessions.create_index(
        [("table_code", 1), ("timestamp", 1)], name="table_ts"
    )
    await db.waiting_sessions.create_index("timestamp", name="ts")
    log.info("indexes ensured on tables and waiting_sessions")


async def _seed_tables(db) -> tuple[int, int]:
    """Returns (inserted, already_present)."""
    inserted = 0
    present = 0
    now = now_utc()
    for code in regular_table_codes():
        digits = int(re.sub(r"[^0-9]", "", code))
        doc = TableDoc(
            code=code,
            is_dynamic=False,
            section=section_for_code(code),
            sort_order=digits,
            status=TableStatus.available,
            version=0,
            categories=[],
            created_at=now,
            updated_at=now,
        ).to_mongo()
        doc.pop("_id", None)
        result = await db.tables.update_one(
            {"code": code},
            {"$setOnInsert": doc},
            upsert=True,
        )
        if result.upserted_id is not None:
            inserted += 1
        else:
            present += 1
    return inserted, present


async def _seed_app_state(db) -> bool:
    """Returns True if it was created on this run."""
    default = AppStateDoc().to_mongo()
    result = await db.app_state.update_one(
        {"_id": AppStateDoc.SINGLETON_ID},
        {"$setOnInsert": default},
        upsert=True,
    )
    return result.upserted_id is not None


async def main() -> int:
    db = get_db()
    log.info(
        "seeding DB %r at %s",
        os.environ.get("DB_NAME"), os.environ.get("MONGO_URL"),
    )

    await _ensure_collection(db, "tables", TABLES_VALIDATOR)
    await _ensure_collection(db, "waiting_sessions", WAITING_SESSIONS_VALIDATOR)
    await _ensure_collection(db, "app_state", APP_STATE_VALIDATOR)
    await _ensure_indexes(db)

    inserted, present = await _seed_tables(db)
    log.info(
        "tables: %d inserted, %d already present (total=%d)",
        inserted, present, inserted + present,
    )

    app_state_created = await _seed_app_state(db)
    log.info(
        "app_state: %s",
        "created" if app_state_created else "already present",
    )

    total_tables = await db.tables.count_documents({})
    total_sessions = await db.waiting_sessions.count_documents({})
    total_app_state = await db.app_state.count_documents({})
    log.info(
        "summary: tables=%d  waiting_sessions=%d (preserved)  app_state=%d",
        total_tables, total_sessions, total_app_state,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
