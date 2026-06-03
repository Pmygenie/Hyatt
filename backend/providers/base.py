"""TableProvider protocol — the abstract interface all providers implement.

Phase D builds LocalProvider. Future phases build APIProvider.
The service layer depends ONLY on this protocol.
"""
from __future__ import annotations

from typing import Any, Optional, Protocol

from models.tables import TableDoc


class BulkImportResult:
    """Result of a bulk import operation (Phase D')."""

    def __init__(self, imported: int = 0, updated: int = 0, skipped: int = 0, errors: list | None = None):
        self.imported = imported
        self.updated = updated
        self.skipped = skipped
        self.errors = errors or []


class TableFilters:
    """Query filters for get_all."""

    def __init__(
        self,
        status: Optional[str] = None,
        category: Optional[str] = None,
        is_dynamic: Optional[bool] = None,
        code_contains: Optional[str] = None,
    ):
        self.status = status
        self.category = category
        self.is_dynamic = is_dynamic
        self.code_contains = code_contains


class TableProvider(Protocol):
    """Abstract table data source. Service layer talks to this only."""

    async def get_all(self, filters: TableFilters | None = None) -> list[TableDoc]: ...

    async def get_by_code(self, code: str) -> TableDoc | None: ...

    async def create(self, data: dict[str, Any]) -> TableDoc: ...

    async def update_status(
        self,
        code: str,
        updates: dict[str, Any],
        expected_version: int,
        required_status: list[str] | None = None,
    ) -> TableDoc | None: ...

    async def delete(self, code: str) -> bool: ...

    async def delete_dynamic_tables(self) -> int: ...

    async def reset_all_tables(self) -> int: ...

    async def bulk_update_categories(
        self, codes: list[str], category: str, add: bool
    ) -> tuple[int, int]: ...
