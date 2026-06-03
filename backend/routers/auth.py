"""Authentication proxy router — CR-0030.

Proxies login/logout requests to the external MyGenie auth API.
Zero local DB involvement. Token management is purely client-side.
"""
from __future__ import annotations

import logging
import os

import httpx
from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel

logger = logging.getLogger("mygenie.auth")

router = APIRouter(prefix="/auth", tags=["auth"])

AUTH_API_URL = os.environ.get("MYGENIE_AUTH_API_URL", "")


class LoginRequest(BaseModel):
    email: str
    password: str


@router.post("/login")
async def login(body: LoginRequest):
    """Proxy login to the external vendor-employee auth API."""
    if not AUTH_API_URL:
        raise HTTPException(status_code=500, detail="Auth API URL not configured")

    url = f"{AUTH_API_URL}/api/v1/auth/vendoremployee/login"
    async with httpx.AsyncClient(timeout=15.0) as client:
        try:
            resp = await client.post(
                url,
                json={"email": body.email, "password": body.password},
                headers={"Content-Type": "application/json"},
            )
        except httpx.RequestError as exc:
            logger.error("Login proxy request failed: %s", exc)
            raise HTTPException(status_code=502, detail="Auth service unreachable")

    if resp.status_code >= 400:
        # Forward the error status and body from the external API
        try:
            error_body = resp.json()
        except Exception:
            error_body = {"detail": resp.text or "Login failed"}
        raise HTTPException(status_code=resp.status_code, detail=error_body)

    return resp.json()


@router.post("/logout")
async def logout(authorization: str = Header(...)):
    """Proxy logout to the external vendor-employee logout API."""
    if not AUTH_API_URL:
        raise HTTPException(status_code=500, detail="Auth API URL not configured")

    url = f"{AUTH_API_URL}/api/v2/vendoremployee/employee-logout"
    async with httpx.AsyncClient(timeout=15.0) as client:
        try:
            resp = await client.post(
                url,
                headers={
                    "Authorization": authorization,
                    "Content-Type": "application/json",
                },
                content="",
            )
        except httpx.RequestError as exc:
            logger.error("Logout proxy request failed: %s", exc)
            raise HTTPException(status_code=502, detail="Auth service unreachable")

    if resp.status_code >= 400:
        try:
            error_body = resp.json()
        except Exception:
            error_body = {"detail": resp.text or "Logout failed"}
        raise HTTPException(status_code=resp.status_code, detail=error_body)

    return resp.json()
