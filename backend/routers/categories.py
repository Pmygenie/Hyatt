"""Categories router — bulk category assignment.

See /app/docs/15_api_blueprint.md §3.6.
"""
from __future__ import annotations

from fastapi import APIRouter

from models.payloads import BulkCategoryPayload
from providers.local_provider import LocalProvider
from services.categories_service import CategoriesService

router = APIRouter(prefix="/tables/categories", tags=["categories"])


def _get_service() -> CategoriesService:
    provider = LocalProvider()
    return CategoriesService(provider=provider)


@router.post("/bulk")
async def bulk_update_categories(body: BulkCategoryPayload):
    """Add or remove a category from multiple tables."""
    svc = _get_service()
    return await svc.bulk_update(body.codes, body.category, body.add)
