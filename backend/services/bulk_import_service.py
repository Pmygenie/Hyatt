"""BulkImportService — CSV/XLSX parsing + validation + upsert.

Handles POST /api/tables/bulk-import.
Creates permanent tables only (is_dynamic=false, categories=[]).
Upserts by code: new → insert, existing → update section/sort_order only.
"""
from __future__ import annotations

import csv
import io
import re
from typing import Any

from openpyxl import load_workbook

from core.time import now_utc
from models.enums import TableStatus
from models.tables import TableDoc
from providers.local_provider import LocalProvider


class BulkImportResult:
    def __init__(self):
        self.imported = 0
        self.updated = 0
        self.skipped = 0
        self.errors: list[dict[str, Any]] = []

    def to_dict(self) -> dict:
        return {
            "imported": self.imported,
            "updated": self.updated,
            "skipped": self.skipped,
            "errors": self.errors,
        }


def _parse_section(val: Any) -> int | None:
    """Parse section value; return None if empty/invalid."""
    if val is None or str(val).strip() == "":
        return None
    try:
        s = int(float(str(val)))
        if 0 <= s <= 4:
            return s
        return -1  # signal invalid
    except (ValueError, TypeError):
        return -1


def _parse_sort_order(val: Any) -> int | None:
    """Parse sort_order value; return None if empty/invalid."""
    if val is None or str(val).strip() == "":
        return None
    try:
        s = int(float(str(val)))
        if s >= 0:
            return s
        return -1
    except (ValueError, TypeError):
        return -1


def _parse_csv(content: bytes) -> list[dict[str, str]]:
    """Parse CSV bytes into list of row dicts."""
    text = content.decode("utf-8-sig")  # handle BOM
    reader = csv.DictReader(io.StringIO(text))
    return list(reader)


def _parse_xlsx(content: bytes) -> list[dict[str, Any]]:
    """Parse XLSX bytes into list of row dicts."""
    wb = load_workbook(filename=io.BytesIO(content), read_only=True, data_only=True)
    ws = wb.active
    rows = list(ws.iter_rows(values_only=True))
    if not rows:
        return []
    # First row = headers
    headers = [str(h).strip().lower() if h else "" for h in rows[0]]
    result = []
    for row in rows[1:]:
        row_dict = {}
        for i, h in enumerate(headers):
            if h and i < len(row):
                row_dict[h] = row[i]
        result.append(row_dict)
    wb.close()
    return result


class BulkImportService:
    def __init__(self, provider: LocalProvider) -> None:
        self.provider = provider

    async def process(self, content: bytes, filename: str) -> BulkImportResult:
        """Parse file, validate rows, upsert into DB."""
        result = BulkImportResult()

        # Detect format
        lower_name = filename.lower()
        if lower_name.endswith(".xlsx"):
            rows = _parse_xlsx(content)
        elif lower_name.endswith(".csv"):
            rows = _parse_csv(content)
        else:
            raise ValueError("Unsupported file format. Use CSV or XLSX.")

        if not rows:
            return result

        # Validate headers — code is required
        first_keys = {k.lower().strip() for k in rows[0].keys()}
        if "code" not in first_keys:
            raise ValueError("Required column 'code' not found in file.")

        now = now_utc()

        for row_num, row in enumerate(rows, start=2):  # row 2 = first data row
            # Normalize keys
            normalized = {k.lower().strip(): v for k, v in row.items()}

            # Extract code
            code = str(normalized.get("code", "") or "").strip()
            if not code:
                result.errors.append({
                    "row": row_num,
                    "code": None,
                    "error": "Missing or empty code",
                })
                result.skipped += 1
                continue

            # Validate code format
            if not re.match(r"^[A-Za-z#0-9\-_ .]+$", code):
                result.errors.append({
                    "row": row_num,
                    "code": code,
                    "error": f"Invalid code format: '{code}'",
                })
                result.skipped += 1
                continue

            # Parse section
            section = _parse_section(normalized.get("section"))
            if section == -1:
                result.errors.append({
                    "row": row_num,
                    "code": code,
                    "error": f"Section must be 0-4, got: '{normalized.get('section')}'",
                })
                result.skipped += 1
                continue

            # Parse sort_order
            sort_order = _parse_sort_order(normalized.get("sort_order"))
            if sort_order == -1:
                result.errors.append({
                    "row": row_num,
                    "code": code,
                    "error": f"Sort order must be >= 0, got: '{normalized.get('sort_order')}'",
                })
                result.skipped += 1
                continue

            # Check if table exists
            existing = await self.provider.get_by_code(code)

            if existing is not None:
                # UPDATE: only section and sort_order
                updates: dict[str, Any] = {}
                if section is not None:
                    updates["section"] = section
                if sort_order is not None:
                    updates["sort_order"] = sort_order

                if updates:
                    updates["updated_at"] = now
                    await self.provider.col.update_one(
                        {"code": code},
                        {"$set": updates},
                    )
                result.updated += 1
            else:
                # INSERT: new permanent table
                doc = TableDoc(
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
                await self.provider.create(doc)
                result.imported += 1

        return result
