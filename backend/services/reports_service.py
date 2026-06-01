"""ReportsService — Mongo aggregation pipelines for the two report tabs.

Phase I (CR-0015 / Δ-14). Endpoint contracts locked in
`/app/docs/discovery/phase_i_discovery.md` §7.
"""
from __future__ import annotations

from datetime import date
from typing import Any, Literal

from motor.motor_asyncio import AsyncIOMotorDatabase

from core.db import get_db
from core.tz import IST, ist_day_bounds, to_ist

COLLECTION = "waiting_sessions"

# CR-0021 (Δ-20): allowed values for the `type` filter at the report layer.
# `"waiting"` — only customer-wait sessions written by `assign()`.
# `"occupied"` — only previous-customer dwell sessions written by
#   `reassign()` / `reserve_from_occupied()`.
# `"all"` — both kinds merged (legacy Δ-14 behaviour).
TypeFilter = Literal["waiting", "occupied", "all"]


def _type_query(type_filter: TypeFilter) -> dict[str, Any]:
    """Build the Mongo `type` predicate for a given filter selection."""
    if type_filter == "all":
        return {}
    # Legacy documents may have been written before the `type` field existed;
    # those default to "waiting" semantics per docs/14_mongodb_schema.md.
    if type_filter == "waiting":
        return {"$or": [{"type": "waiting"}, {"type": {"$exists": False}}]}
    return {"type": "occupied"}


class ReportsService:
    def __init__(self, db: AsyncIOMotorDatabase | None = None) -> None:
        self.db = db if db is not None else get_db()
        self.col = self.db[COLLECTION]

    # ── Tab 1: Current Date Report ─────────────────────────────────────────

    async def current_date_report(
        self,
        from_d: date,
        to_d: date,
        type_filter: TypeFilter = "waiting",
    ) -> dict[str, Any]:
        """Per-room summary + per-session list across the IST date range.

        CR-0021 (Δ-20): `type_filter` defaults to `"waiting"` so the UI
        no longer mixes `type="occupied"` rows into the customer-wait
        aggregate. Pass `"all"` for the legacy Δ-14 merged view, or
        `"occupied"` to inspect previous-customer dwell durations.
        """
        utc_start, _ = ist_day_bounds(from_d)
        _, utc_end = ist_day_bounds(to_d)

        # Pull sessions in range, optionally filtered by `type`,
        # sorted by table_code, timestamp asc.
        query = {"timestamp": {"$gte": utc_start, "$lte": utc_end}}
        query.update(_type_query(type_filter))
        cursor = self.col.find(query).sort([("table_code", 1), ("timestamp", 1)])

        rooms_map: dict[str, dict] = {}
        all_seconds: list[int] = []

        async for doc in cursor:
            code = doc["table_code"]
            seconds = int(doc["seconds"])
            ts = doc["timestamp"]
            all_seconds.append(seconds)
            r = rooms_map.setdefault(
                code, {"code": code, "sessions": [], "n": 0,
                       "_sum": 0, "max_seconds": 0, "min_seconds": None}
            )
            r["sessions"].append({
                "n": r["n"] + 1,
                "timestamp_ist": to_ist(ts).isoformat(),
                "seconds": seconds,
                "type": doc.get("type", "waiting"),
            })
            r["n"] += 1
            r["_sum"] += seconds
            r["max_seconds"] = max(r["max_seconds"], seconds)
            r["min_seconds"] = seconds if r["min_seconds"] is None else min(r["min_seconds"], seconds)

        rooms = []
        for code in sorted(rooms_map.keys()):
            r = rooms_map[code]
            r["avg_seconds"] = int(r["_sum"] // r["n"]) if r["n"] else 0
            r.pop("_sum", None)
            if r["min_seconds"] is None:
                r["min_seconds"] = 0
            rooms.append(r)

        total_n = len(all_seconds)
        return {
            "from": from_d.isoformat(),
            "to": to_d.isoformat(),
            "summary": {
                "total_rooms": len(rooms),
                "total_sessions": total_n,
                "avg_seconds": int(sum(all_seconds) // total_n) if total_n else 0,
                "max_seconds": max(all_seconds) if all_seconds else 0,
                "min_seconds": min(all_seconds) if all_seconds else 0,
            },
            "rooms": rooms,
        }

    # ── Tab 2: Day Wise Report ─────────────────────────────────────────────

    async def day_wise_report(
        self,
        from_d: date,
        to_d: date,
        type_filter: TypeFilter = "waiting",
    ) -> dict[str, Any]:
        """Per-day aggregation across the IST date range.

        CR-0021 (Δ-20): see `current_date_report` for `type_filter`
        semantics — defaults to `"waiting"`.
        """
        utc_start, _ = ist_day_bounds(from_d)
        _, utc_end = ist_day_bounds(to_d)

        query = {"timestamp": {"$gte": utc_start, "$lte": utc_end}}
        query.update(_type_query(type_filter))
        cursor = self.col.find(query).sort("timestamp", 1)

        days_map: dict[str, dict] = {}
        all_seconds: list[int] = []
        all_rooms: set[str] = set()

        async for doc in cursor:
            seconds = int(doc["seconds"])
            ts = doc["timestamp"]
            ist_date = to_ist(ts).date().isoformat()
            d = days_map.setdefault(
                ist_date,
                {"date": ist_date, "rooms_set": set(), "sessions": 0,
                 "_sum": 0, "max_seconds": 0, "min_seconds": None},
            )
            d["rooms_set"].add(doc["table_code"])
            d["sessions"] += 1
            d["_sum"] += seconds
            d["max_seconds"] = max(d["max_seconds"], seconds)
            d["min_seconds"] = seconds if d["min_seconds"] is None else min(d["min_seconds"], seconds)

            all_seconds.append(seconds)
            all_rooms.add(doc["table_code"])

        days = []
        for ist_date in sorted(days_map.keys()):
            d = days_map[ist_date]
            d["rooms"] = len(d.pop("rooms_set"))
            d["avg_seconds"] = int(d["_sum"] // d["sessions"]) if d["sessions"] else 0
            d.pop("_sum", None)
            if d["min_seconds"] is None:
                d["min_seconds"] = 0
            days.append(d)

        total_n = len(all_seconds)
        return {
            "from": from_d.isoformat(),
            "to": to_d.isoformat(),
            "summary": {
                "total_days": len(days),
                "total_rooms": len(all_rooms),
                "total_sessions": total_n,
                "avg_seconds": int(sum(all_seconds) // total_n) if total_n else 0,
                "max_seconds": max(all_seconds) if all_seconds else 0,
                "min_seconds": min(all_seconds) if all_seconds else 0,
            },
            "days": days,
        }
