"""Phase J — Provider architecture invariant tests (C-01)."""
from __future__ import annotations

import ast
from pathlib import Path

import pytest

SERVICES_DIR = Path(__file__).resolve().parent.parent / "services"


def _get_imports(filepath: Path) -> set[str]:
    """Extract all import module names from a Python file."""
    source = filepath.read_text()
    tree = ast.parse(source)
    modules = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                modules.add(alias.name.split(".")[0])
        elif isinstance(node, ast.ImportFrom):
            if node.module:
                modules.add(node.module.split(".")[0])
    return modules


def test_tables_service_no_motor():
    """ARCH-01 (C-01): tables_service.py must NOT import motor."""
    imports = _get_imports(SERVICES_DIR / "tables_service.py")
    assert "motor" not in imports, "tables_service.py imports motor — violates C-01"


def test_app_state_service_no_motor():
    """ARCH-02: app_state_service.py must NOT import motor."""
    imports = _get_imports(SERVICES_DIR / "app_state_service.py")
    assert "motor" not in imports


def test_categories_service_no_motor():
    """ARCH-03: categories_service.py must NOT import motor."""
    imports = _get_imports(SERVICES_DIR / "categories_service.py")
    assert "motor" not in imports
