"""AppStateService — global app state management.

Handles: get, patch, start_breakfast, reset.
Reset orchestrates across tables (provider) + app_state (repo).
"""
from __future__ import annotations

from typing import Optional

from models.app_state import AppStateDoc
from models.enums import Category
from providers.local_provider import LocalProvider
from repositories.app_state_repo import AppStateRepository


class AppStateService:
    def __init__(
        self,
        provider: LocalProvider,
        app_state_repo: AppStateRepository,
    ) -> None:
        self.provider = provider
        self.app_state_repo = app_state_repo

    async def get(self) -> AppStateDoc:
        return await self.app_state_repo.get()

    async def patch(
        self,
        selected_tables: Optional[list[str]] = None,
        active_category_filters: Optional[list[Category]] = None,
    ) -> AppStateDoc:
        fields = {}
        if selected_tables is not None:
            fields["selected_tables"] = selected_tables
        if active_category_filters is not None:
            fields["active_category_filters"] = [
                c.value if hasattr(c, "value") else c for c in active_category_filters
            ]
        return await self.app_state_repo.patch(**fields)

    async def start_breakfast(self) -> AppStateDoc:
        """Sets breakfast_started=true, clears selected_tables."""
        return await self.app_state_repo.patch(
            breakfast_started=True,
            selected_tables=[],
        )

    async def reset(self) -> dict:
        """Reset all tables to available, delete dynamics, reset app state.
        Waiting sessions are PRESERVED.
        """
        # 1. Reset all regular tables to available
        reset_count = await self.provider.reset_all_tables()

        # 2. Delete all dynamic tables
        deleted_dynamic = await self.provider.delete_dynamic_tables()

        # 3. Reset app state
        app_state = await self.app_state_repo.patch(
            breakfast_started=False,
            selected_tables=[],
            active_category_filters=[],
        )

        return {
            "app_state": app_state,
            "reset_count": reset_count + deleted_dynamic,
        }
