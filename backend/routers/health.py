"""Health / readiness endpoints."""
from __future__ import annotations

from fastapi import APIRouter, HTTPException

from core.db import ping

router = APIRouter(tags=["health"])


@router.get("/healthz")
async def healthz() -> dict[str, str]:
    """Liveness + readiness probe.

    Returns 200 if Mongo `ping` succeeds, 503 otherwise.
    """
    try:
        await ping()
    except Exception as exc:  # noqa: BLE001 — surface any DB error as 503
        raise HTTPException(status_code=503, detail=f"mongo_unavailable: {exc!s}")
    return {"status": "ok"}
