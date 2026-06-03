"""Tables router — query + mutator + CRUD endpoints.

Thin HTTP layer. Validates request, delegates to TablesService.
See /app/docs/15_api_blueprint.md §3.3, §3.4, §3.8, §3.9.
"""
from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, File, Header, Query, Response, UploadFile

from models.payloads import (
    AdminTableCreatePayload,
    AssignPayload,
    ClosePayload,
    DynamicTablePayload,
    ReservePayload,
    TableUpdatePayload,
)
from providers.local_provider import LocalProvider
from repositories.waiting_sessions_repo import WaitingSessionsRepository
from services.bulk_import_service import BulkImportService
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


# ── State Machine Mutators ─────────────────────────────────────────────────


@router.post("/{code}/reserve")
async def reserve_table(
    code: str,
    body: ReservePayload,
    if_match: Optional[str] = Header(None, alias="If-Match"),
):
    """Available -> Reserved."""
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
    """Available/Reserved -> Occupied."""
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
    """Reserved -> Available. Comment required."""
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
    """Occupied -> Available. No waiting session written (R-02)."""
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
    """Occupied -> Occupied (timer resets). Preserves items, bill, comments."""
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
    """Occupied -> Reserved. Preserves comments."""
    svc = _get_service()
    version = _parse_version(if_match)
    table = await svc.reserve_from_occupied(code, body, version)
    return table.model_dump(mode="json")


# ── Table Creation (two paths) ─────────────────────────────────────────────


@router.post("/dynamic", status_code=201)
async def create_dynamic_table(body: DynamicTablePayload):
    """Hostess operational flow: create a dynamic (NR) table.
    Empty name -> 'WC-<N+1>'.
    """
    svc = _get_service()
    table = await svc.add_dynamic(body.name)
    return table.model_dump(mode="json")


@router.post("", status_code=201)
async def create_table(body: AdminTableCreatePayload):
    """Admin CRUD: create a permanent table.
    Always is_dynamic=false, categories=[].
    """
    svc = _get_service()
    table = await svc.create_permanent(
        code=body.code,
        section=body.section,
        sort_order=body.sort_order,
    )
    return table.model_dump(mode="json")


# ── Table Update & Delete (Phase D' CRUD) ──────────────────────────────────


@router.put("/{code}")
async def update_table(code: str, body: TableUpdatePayload):
    """Admin CRUD: update table metadata (section, sort_order only)."""
    svc = _get_service()
    table = await svc.update_table(
        code=code,
        section=body.section,
        sort_order=body.sort_order,
    )
    return table.model_dump(mode="json")


@router.delete("/{code}", status_code=204)
async def delete_table(
    code: str,
    force: bool = Query(False),
):
    """Admin CRUD: delete a table. Requires ?force=true if not available."""
    svc = _get_service()
    await svc.delete_table(code=code, force=force)
    return Response(status_code=204)


# ── Bulk Import (Phase D') ─────────────────────────────────────────────────


@router.post("/bulk-import")
async def bulk_import_tables(file: UploadFile = File(...)):
    """Upload CSV or XLSX to bulk-create/update permanent tables.
    Columns: code (required), section, sort_order.
    is_dynamic and categories are excluded.
    """
    if not file.filename:
        return {"error": "No file provided"}, 422

    content = await file.read()
    provider = LocalProvider()
    svc = BulkImportService(provider=provider)

    try:
        result = await svc.process(content, file.filename)
    except ValueError as e:
        from fastapi import HTTPException
        raise HTTPException(status_code=422, detail=str(e))

    return result.to_dict()
