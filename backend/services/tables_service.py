"""TablesService — state-machine mutators + dynamic table management.

Business logic layer. Talks ONLY to the TableProvider interface,
never to Motor/MongoDB directly. See /app/docs/21_dual_mode_architecture.md.

State transitions follow /app/docs/03_table_state_machine.md exactly.
Field lifecycle follows §4 of that document.
"""
from __future__ import annotations

from typing import Optional

from fastapi import HTTPException

from core.errors import ErrorCode
from core.time import ensure_utc, now_utc
from models.enums import TableStatus
from models.payloads import AssignPayload, ReservePayload
from models.tables import TableDoc
from models.waiting_sessions import WaitingSessionDoc
from providers.base import TableFilters
from providers.local_provider import LocalProvider
from repositories.waiting_sessions_repo import WaitingSessionsRepository


def _format_clock_time(dt) -> str:
    """Format a datetime as '9:42 AM' style string (Flutter parity)."""
    hour = dt.hour % 12 or 12
    minute = dt.minute
    ampm = "AM" if dt.hour < 12 else "PM"
    return f"{hour}:{minute:02d} {ampm}"


def _compute_guests(adult: Optional[int], children: Optional[int]) -> Optional[int]:
    """Compute total guests from adult + children. Returns None if both are None."""
    if adult is None and children is None:
        return None
    return (adult or 0) + (children or 0)


def _trim_or_none(s: Optional[str]) -> Optional[str]:
    """Trim string; return None if empty/whitespace (F-02 parity)."""
    if s is None:
        return None
    trimmed = s.strip()
    return trimmed if trimmed else None


class TablesService:
    """Orchestrates table state transitions.

    Each mutator:
    1. Validates the current state.
    2. Builds the field update dict per §03 §4.
    3. Delegates to the provider for the atomic update.
    4. Writes side-effects (waiting sessions) if needed.
    """

    def __init__(
        self,
        provider: LocalProvider,
        sessions_repo: WaitingSessionsRepository,
    ) -> None:
        self.provider = provider
        self.sessions_repo = sessions_repo

    # ── Queries ────────────────────────────────────────────────────────────

    async def list_tables(
        self,
        *,
        status: Optional[str] = None,
        category: Optional[str] = None,
        is_dynamic: Optional[bool] = None,
        code_contains: Optional[str] = None,
    ) -> list[TableDoc]:
        filters = TableFilters(
            status=status,
            category=category,
            is_dynamic=is_dynamic,
            code_contains=code_contains,
        )
        return await self.provider.get_all(filters)

    async def get_table(self, code: str) -> TableDoc:
        table = await self.provider.get_by_code(code)
        if table is None:
            raise HTTPException(
                status_code=404,
                detail={"error": ErrorCode.not_found, "detail": f"Table {code} not found"},
            )
        return table

    # ── Mutators ───────────────────────────────────────────────────────────

    async def reserve(self, code: str, body: ReservePayload, version: int) -> TableDoc:
        """Available → Reserved. Comments cleared. No waiting session."""
        now = now_utc()
        table_number = _trim_or_none(body.table_number)

        updates = {
            "status": TableStatus.reserved.value,
            "guests": _compute_guests(body.adult, body.children),
            "adult": body.adult,
            "children": body.children,
            "table_number": table_number,
            "location_type": body.location_type.value if body.location_type else None,
            "comments": None,  # Always cleared on Reserve (Flutter line 3547)
            "reservation_time": _format_clock_time(now),
            "waiting_start_time": now,
            "occupied_time": None,
            "items": None,
            "bill_amount": None,
        }

        result = await self._update_with_state_check(
            code, version, updates, required_status=["available"]
        )
        return result

    async def assign(self, code: str, body: AssignPayload, version: int) -> TableDoc:
        """Available/Reserved → Occupied. If was reserved, writes waiting session."""
        now = now_utc()

        # Load current doc to check state and compute waiting duration
        old = await self._get_current(code)
        if old.status not in (TableStatus.available.value, TableStatus.reserved.value, "available", "reserved"):
            await self._raise_conflict(code, old, "available or reserved")

        was_reserved = old.status in (TableStatus.reserved.value, "reserved")

        # Build updates — use form values or keep existing (Flutter ?? fallback)
        table_number = _trim_or_none(body.table_number) if body.table_number is not None else old.table_number
        comments = _trim_or_none(body.comments) if body.comments is not None else None

        updates = {
            "status": TableStatus.occupied.value,
            "adult": body.adult if body.adult is not None else old.adult,
            "children": body.children if body.children is not None else old.children,
            "table_number": table_number,
            "location_type": (body.location_type.value if body.location_type else None) or old.location_type,
            "occupied_time": now,
            "items": 0,
            "bill_amount": "\u20b90",  # "₹0"
            "waiting_start_time": None,
            "comments": comments,
        }
        # Compute guests from final adult/children
        final_adult = updates["adult"]
        final_children = updates["children"]
        updates["guests"] = _compute_guests(final_adult, final_children)

        result = await self.provider.update_status(
            code, updates, version, required_status=["available", "reserved"]
        )
        if result is None:
            current = await self.provider.get_by_code(code)
            if current is None:
                raise HTTPException(
                    status_code=404,
                    detail={"error": ErrorCode.not_found, "detail": f"Table {code} not found"},
                )
            await self._raise_conflict(code, current, "available or reserved")

        # Write waiting session if was reserved
        if was_reserved and old.waiting_start_time is not None:
            wait_seconds = int((now - ensure_utc(old.waiting_start_time)).total_seconds())
            if wait_seconds > 0:
                session = WaitingSessionDoc(
                    table_code=code,
                    seconds=wait_seconds,
                    timestamp=now,
                    type="waiting",
                    adult=result.adult,
                    children=result.children,
                    location_type=result.location_type,
                    comments=result.comments,
                    created_at=now,
                )
                await self.sessions_repo.insert(session)

        return result

    async def close(self, code: str, comments: str, version: int) -> TableDoc | dict:
        """Reserved → Available. Comment required. Dynamic tables deleted.
        No waiting session written.
        """
        # Validate comment (belt + suspenders with Pydantic ClosePayload)
        if not comments or not comments.strip():
            raise HTTPException(
                status_code=422,
                detail={
                    "error": ErrorCode.validation_error,
                    "detail": "Please enter a comment before closing",
                },
            )

        old = await self._get_current(code)
        if old.status not in (TableStatus.reserved.value, "reserved"):
            await self._raise_conflict(code, old, "reserved")

        if old.is_dynamic:
            # Dynamic table: delete entirely
            await self.provider.update_status(
                code, self._available_reset_fields(), version,
                required_status=["reserved"]
            )
            await self.provider.delete(code)
            return {"deleted": True, "code": code}

        # Regular table: reset to available
        result = await self._update_with_state_check(
            code, version, self._available_reset_fields(), required_status=["reserved"]
        )
        return result

    async def clear(self, code: str, version: int) -> TableDoc | dict:
        """Occupied → Available. NO waiting session (R-02 preserved).
        Dynamic tables deleted.
        """
        old = await self._get_current(code)
        if old.status not in (TableStatus.occupied.value, "occupied"):
            await self._raise_conflict(code, old, "occupied")

        if old.is_dynamic:
            await self.provider.update_status(
                code, self._available_reset_fields(), version,
                required_status=["occupied"]
            )
            await self.provider.delete(code)
            return {"deleted": True, "code": code}

        result = await self._update_with_state_check(
            code, version, self._available_reset_fields(), required_status=["occupied"]
        )
        return result

    async def reassign(self, code: str, body: ReservePayload, version: int) -> TableDoc:
        """Occupied → Occupied (timer resets). Writes occupied session.
        Preserves comments, items, bill_amount (Decisions D2, D3).
        """
        now = now_utc()
        old = await self._get_current(code)
        if old.status not in (TableStatus.occupied.value, "occupied"):
            await self._raise_conflict(code, old, "occupied")

        table_number = _trim_or_none(body.table_number) if body.table_number is not None else old.table_number

        updates = {
            "status": TableStatus.occupied.value,
            "adult": body.adult if body.adult is not None else old.adult,
            "children": body.children if body.children is not None else old.children,
            "table_number": table_number,
            "location_type": (body.location_type.value if body.location_type else None) or old.location_type,
            "occupied_time": now,
            # D2: items and bill_amount PRESERVED
            # D3: comments PRESERVED
        }
        final_adult = updates["adult"]
        final_children = updates["children"]
        updates["guests"] = _compute_guests(final_adult, final_children)

        result = await self.provider.update_status(
            code, updates, version, required_status=["occupied"]
        )
        if result is None:
            current = await self.provider.get_by_code(code)
            await self._raise_conflict(code, current, "occupied")

        # Write occupied session for the previous duration
        if old.occupied_time is not None:
            prev_seconds = int((now - ensure_utc(old.occupied_time)).total_seconds())
            if prev_seconds > 0:
                session = WaitingSessionDoc(
                    table_code=code,
                    seconds=prev_seconds,
                    timestamp=now,
                    type="occupied",
                    adult=old.adult,
                    children=old.children,
                    location_type=old.location_type,
                    comments=old.comments,
                    created_at=now,
                )
                await self.sessions_repo.insert(session)

        return result

    async def reserve_from_occupied(
        self, code: str, body: ReservePayload, version: int
    ) -> TableDoc:
        """Occupied → Reserved. Writes occupied session.
        Preserves comments (Decision D4).
        """
        now = now_utc()
        old = await self._get_current(code)
        if old.status not in (TableStatus.occupied.value, "occupied"):
            await self._raise_conflict(code, old, "occupied")

        table_number = _trim_or_none(body.table_number) if body.table_number is not None else old.table_number

        updates = {
            "status": TableStatus.reserved.value,
            "adult": body.adult if body.adult is not None else old.adult,
            "children": body.children if body.children is not None else old.children,
            "table_number": table_number,
            "location_type": (body.location_type.value if body.location_type else None) or old.location_type,
            "waiting_start_time": now,
            "reservation_time": _format_clock_time(now),
            "occupied_time": None,
            "items": None,
            "bill_amount": None,
            # D4: comments PRESERVED (not in updates = keep existing)
        }
        final_adult = updates["adult"]
        final_children = updates["children"]
        updates["guests"] = _compute_guests(final_adult, final_children)

        result = await self.provider.update_status(
            code, updates, version, required_status=["occupied"]
        )
        if result is None:
            current = await self.provider.get_by_code(code)
            await self._raise_conflict(code, current, "occupied")

        # Write occupied session
        if old.occupied_time is not None:
            prev_seconds = int((now - ensure_utc(old.occupied_time)).total_seconds())
            if prev_seconds > 0:
                session = WaitingSessionDoc(
                    table_code=code,
                    seconds=prev_seconds,
                    timestamp=now,
                    type="occupied",
                    adult=old.adult,
                    children=old.children,
                    location_type=old.location_type,
                    comments=old.comments,
                    created_at=now,
                )
                await self.sessions_repo.insert(session)

        return result

    async def add_dynamic(self, name: Optional[str]) -> TableDoc:
        """Create a new dynamic (NR) table. Empty name → 'WC-<N+1>'."""
        now = now_utc()
        resolved_name = _trim_or_none(name)

        if resolved_name is None:
            # Auto-generate WC-N+1
            count = await self.provider.count_by_code_prefix("WC")
            resolved_name = f"WC-{count + 1}"

        # Check uniqueness
        existing = await self.provider.get_by_code(resolved_name)
        if existing is not None:
            raise HTTPException(
                status_code=409,
                detail={
                    "error": ErrorCode.code_conflict,
                    "detail": f"Table with code '{resolved_name}' already exists",
                },
            )

        doc_data = TableDoc(
            code=resolved_name,
            is_dynamic=True,
            section=None,
            sort_order=None,
            status=TableStatus.available,
            version=0,
            categories=[],
            created_at=now,
            updated_at=now,
        ).to_mongo()

        return await self.provider.create(doc_data)

    async def create_permanent(
        self,
        code: str,
        section: Optional[int] = None,
        sort_order: Optional[int] = None,
    ) -> TableDoc:
        """Create a permanent table (admin CRUD). Always is_dynamic=false, categories=[]."""
        now = now_utc()
        code = code.strip()
        if not code:
            raise HTTPException(
                status_code=422,
                detail={"error": ErrorCode.validation_error, "detail": "Code is required"},
            )

        existing = await self.provider.get_by_code(code)
        if existing is not None:
            raise HTTPException(
                status_code=409,
                detail={
                    "error": ErrorCode.code_conflict,
                    "detail": f"Table with code '{code}' already exists",
                },
            )

        doc_data = TableDoc(
            code=code,
            is_dynamic=False,
            section=section,
            sort_order=sort_order,
            status=TableStatus.available,
            version=0,
            categories=[],
            created_at=now,
            updated_at=now,
        ).to_mongo()

        return await self.provider.create(doc_data)

    async def update_table(
        self,
        code: str,
        section: Optional[int] = None,
        sort_order: Optional[int] = None,
    ) -> TableDoc:
        """Update table metadata (section, sort_order only). Admin CRUD."""
        table = await self._get_current(code)

        updates = {}
        # Only update fields that were explicitly provided (not None)
        if section is not None:
            updates["section"] = section
        if sort_order is not None:
            updates["sort_order"] = sort_order

        if not updates:
            return table

        updates["updated_at"] = now_utc()
        await self.provider.col.update_one(
            {"code": code},
            {"$set": updates},
        )
        return await self._get_current(code)

    async def delete_table(self, code: str, force: bool = False) -> None:
        """Delete a table. Requires force=true if not available."""
        table = await self._get_current(code)

        if table.status != TableStatus.available.value and table.status != "available" and not force:
            raise HTTPException(
                status_code=409,
                detail={
                    "error": ErrorCode.stale_or_invalid_state,
                    "detail": (
                        f"Table {code} is currently {table.status}. "
                        "Use ?force=true to delete regardless of status."
                    ),
                },
            )

        deleted = await self.provider.delete(code)
        if not deleted:
            raise HTTPException(
                status_code=404,
                detail={"error": ErrorCode.not_found, "detail": f"Table {code} not found"},
            )

    # ── Helpers ────────────────────────────────────────────────────────────

    async def _get_current(self, code: str) -> TableDoc:
        """Load a table or raise 404."""
        table = await self.provider.get_by_code(code)
        if table is None:
            raise HTTPException(
                status_code=404,
                detail={"error": ErrorCode.not_found, "detail": f"Table {code} not found"},
            )
        return table

    async def _update_with_state_check(
        self,
        code: str,
        version: int,
        updates: dict,
        required_status: list[str],
    ) -> TableDoc:
        """Apply an update; raise 409 if version or status mismatched."""
        result = await self.provider.update_status(
            code, updates, version, required_status=required_status
        )
        if result is None:
            current = await self.provider.get_by_code(code)
            if current is None:
                raise HTTPException(
                    status_code=404,
                    detail={"error": ErrorCode.not_found, "detail": f"Table {code} not found"},
                )
            expected_str = " or ".join(required_status)
            await self._raise_conflict(code, current, expected_str)
        return result

    async def _raise_conflict(
        self, code: str, current: TableDoc | None, expected: str
    ):
        """Raise a 409 with the current table state for client refresh."""
        current_data = None
        if current:
            current_data = current.model_dump(mode="json")
        raise HTTPException(
            status_code=409,
            detail={
                "error": ErrorCode.stale_or_invalid_state,
                "detail": f"Table {code} is not {expected} (current status: {current.status if current else 'unknown'})",
                "current": current_data,
            },
        )

    @staticmethod
    def _available_reset_fields() -> dict:
        """Fields to set when resetting a table to available."""
        return {
            "status": TableStatus.available.value,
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
        }
