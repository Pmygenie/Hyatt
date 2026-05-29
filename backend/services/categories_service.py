"""CategoriesService — bulk category assignment.

Uses provider for category updates (bypasses state machine — categories
are metadata, not state transitions).
"""
from __future__ import annotations

from models.enums import Category
from providers.local_provider import LocalProvider


class CategoriesService:
    def __init__(self, provider: LocalProvider) -> None:
        self.provider = provider

    async def bulk_update(
        self, codes: list[str], category: Category, add: bool
    ) -> dict:
        cat_value = category.value if hasattr(category, "value") else category
        matched, modified = await self.provider.bulk_update_categories(
            codes, cat_value, add
        )
        return {"matched": matched, "modified": modified}
