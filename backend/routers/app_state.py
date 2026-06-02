"""App state router — global flags (breakfast, filters, reset).

See /app/docs/15_api_blueprint.md §3.2.
"""
from __future__ import annotations

from fastapi import APIRouter

from models.payloads import AppStatePatchPayload
from providers.local_provider import LocalProvider
from repositories.app_state_repo import AppStateRepository
from services.app_state_service import AppStateService

router = APIRouter(prefix="/app", tags=["app-state"])


def _get_service() -> AppStateService:
    provider = LocalProvider()
    app_state_repo = AppStateRepository()
    return AppStateService(provider=provider, app_state_repo=app_state_repo)


@router.get("/state")
async def get_app_state():
    """Load global app state."""
    svc = _get_service()
    state = await svc.get()
    return state.model_dump(mode="json")


@router.patch("/state")
async def patch_app_state(body: AppStatePatchPayload):
    """Partial update of app state (selected_tables, active_category_filters)."""
    svc = _get_service()
    state = await svc.patch(
        selected_tables=body.selected_tables,
        active_category_filters=body.active_category_filters,
    )
    return state.model_dump(mode="json")


@router.post("/start-breakfast")
async def start_breakfast():
    """Start breakfast service. Sets breakfast_started=true, clears selected_tables."""
    svc = _get_service()
    state = await svc.start_breakfast()
    return state.model_dump(mode="json")


@router.post("/reset")
async def reset():
    """Reset all tables, delete dynamics, clear app state. Sessions PRESERVED."""
    svc = _get_service()
    result = await svc.reset()
    return {
        "app_state": result["app_state"].model_dump(mode="json"),
        "reset_count": result["reset_count"],
    }
