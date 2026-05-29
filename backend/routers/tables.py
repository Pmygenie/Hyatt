"""Tables router — query + mutator endpoints.

Thin HTTP layer. Validates request, delegates to TablesService.
See /app/docs/15_api_blueprint.md §3.3 and §3.4.
"""
from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, Header, Query

from models.payloads import AssignPayload, ClosePayload, DynamicTablePayload, ReservePayload
from providers.local_provider import LocalProvider
from repositories.waiting_sessions_repo import WaitingSessionsRepository
from services.tables_service import TablesService

router = APIRouter(prefix="/tables", tags=["tables"])


def _get_service() -> TablesService:
    provider = LocalProvider()
    sessions_repo = WaitingSessionsRepository()
    return TablesService(provider=provider, sessions_repo=sessions_repo)


def _parse_version(if_match: Optional[str]) -> int:
    """Extract version from If-Match header, default 0 if not provided."""
    if if_match is None:
        return 0
    try:
        return int(if_match.strip('"'))
    except (ValueError, TypeError):
        return 0


# ── Queries ────────────────────────────────────────────────────────────────


@router.get("")
async def list_tables(
    status: Optional[str] = Query(None),
    category: Optional[str] = Query(None),
    is_dynamic: Optional[bool] = Query(None),
    code_contains: Optional[str] = Query(None),
):
    """List all tables with optional filters."""
    svc = _get_service()
    tables = await svc.list_tables(
        status=status,
        category=category,
        is_dynamic=is_dynamic,
        code_contains=code_contains,
    )
    return [t.model_dump(mode="json") for t in tables]


@router.get("/{code}")
async def get_table(code: str):
    """Get a single table by code."""
    svc = _get_service()
    table = await svc.get_table(code)
    return table.model_dump(mode="json")


# ── Mutators ───────────────────────────────────────────────────────────────


@router.post("/{code}/reserve")
async def reserve_table(
    code: str,
    body: ReservePayload,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Available → Reserved."""
    svc = _get_service()
    version = _parse_version(if_match)
    table = await svc.reserve(code, body, version)
    return table.model_dump(mode="json")


@router.post("/{code}/assign")
async def assign_table(
    code: str,
    body: AssignPayload,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Available/Reserved → Occupied."""
    svc = _get_service()
    version = _parse_version(if_match)
    table = await svc.assign(code, body, version)
    return table.model_dump(mode="json")


@router.post("/{code}/close")
async def close_table(
    code: str,
    body: ClosePayload,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Reserved → Available. Comment required."""
    svc = _get_service()
    version = _parse_version(if_match)
    result = await svc.close(code, body.comments, version)
    if isinstance(result, dict):
        return result
    return result.model_dump(mode="json")


@router.post("/{code}/clear")
async def clear_table(
    code: str,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Occupied → Available. No waiting session written (R-02)."""
    svc = _get_service()
    version = _parse_version(if_match)
    result = await svc.clear(code, version)
    if isinstance(result, dict):
        return result
    return result.model_dump(mode="json")


@router.post("/{code}/reassign")
async def reassign_table(
    code: str,
    body: ReservePayload,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Occupied → Occupied (timer resets). Decision D2/D3: preserves items, bill, comments."""
    svc = _get_service()
    version = _parse_version(if_match)
    table = await svc.reassign(code, body, version)
    return table.model_dump(mode="json")


@router.post("/{code}/reserve-from-occupied")
async def reserve_from_occupied(
    code: str,
    body: ReservePayload,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Occupied → Reserved. Decision D4: preserves comments."""
    svc = _get_service()
    version = _parse_version(if_match)
    table = await svc.reserve_from_occupied(code, body, version)
    return table.model_dump(mode="json")


# ── Dynamic table creation ─────────────────────────────────────────────────


@router.post("", status_code=201)
async def create_dynamic_table(body: DynamicTablePayload):
    """Create a new dynamic (NR) table. Empty name → 'WC-<N+1>'."""
    svc = _get_service()
    table = await svc.add_dynamic(body.name)
    return table.model_dump(mode="json")
