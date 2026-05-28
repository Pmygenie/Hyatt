"""Centralised settings.

Reads from environment variables (loaded by server.py via python-dotenv).
Per platform rules: omit fallback defaults so missing config fails fast.
"""
from __future__ import annotations

import os
from functools import lru_cache

from pydantic import BaseModel


class Settings(BaseModel):
    """Phase B placeholder settings; expanded in Phase C+."""

    mongo_url: str
    db_name: str
    cors_origins: str = "*"  # split on "," in server.py

    @classmethod
    def from_env(cls) -> "Settings":
        return cls(
            mongo_url=os.environ["MONGO_URL"],
            db_name=os.environ["DB_NAME"],
            cors_origins=os.environ.get("CORS_ORIGINS", "*"),
        )


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings.from_env()
