"""MyGenie Hostess backend — FastAPI app entrypoint.

Phase B: minimal skeleton.
- Loads env via python-dotenv.
- Mounts the `/api` router prefix (per platform ingress rules).
- Exposes `GET /api/healthz` (Mongo ping).
- CORS configured from env.

Business endpoints land in subsequent phases (see /app/docs/18_phased_migration_roadmap.md).
"""
from __future__ import annotations

import logging
from contextlib import asynccontextmanager
from pathlib import Path

from dotenv import load_dotenv
from fastapi import APIRouter, FastAPI
from starlette.middleware.cors import CORSMiddleware

# Load .env BEFORE importing settings/db (those read os.environ at import time)
ROOT_DIR = Path(__file__).parent
load_dotenv(ROOT_DIR / ".env")

from core.config import get_settings  # noqa: E402
from core.db import get_client, ping  # noqa: E402
from routers import health as health_router  # noqa: E402
from routers import tables as tables_router  # noqa: E402
from routers import app_state as app_state_router  # noqa: E402
from routers import categories as categories_router  # noqa: E402
from routers import reports as reports_router  # noqa: E402
from routers import auth as auth_router  # noqa: E402  # noqa: E402

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
)
logger = logging.getLogger("mygenie")


@asynccontextmanager
async def lifespan(app: FastAPI):  # noqa: ARG001 — FastAPI signature
    """Startup/shutdown hooks."""
    try:
        await ping()
        logger.info("MongoDB ping OK")
    except Exception as exc:  # noqa: BLE001
        logger.warning("MongoDB ping failed at startup: %s", exc)
    yield
    get_client().close()
    logger.info("MongoDB client closed")


settings = get_settings()

app = FastAPI(
    title="MyGenie Hostess API",
    version="0.2.0-phase-d",
    lifespan=lifespan,
    # OpenAPI docs available at /api/docs once we add a custom prefix; for
    # Phase B we keep FastAPI defaults at /docs (preview-only).
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_credentials=True,
    allow_origins=settings.cors_origins.split(","),
    allow_methods=["*"],
    allow_headers=["*"],
)

# All business endpoints mount under /api
api_router = APIRouter(prefix="/api")
api_router.include_router(health_router.router)
# IMPORTANT: categories router must be registered BEFORE tables router
# because /tables/categories/bulk must not be caught by /tables/{code}
api_router.include_router(categories_router.router)
api_router.include_router(tables_router.router)
api_router.include_router(app_state_router.router)
api_router.include_router(reports_router.router)
api_router.include_router(auth_router.router)


@api_router.get("/")
async def api_root() -> dict[str, str]:
    """Discovery root for the API surface."""
    return {
        "service": "mygenie-hostess",
        "version": "0.1.0-phase-b",
        "status": "ok",
    }


app.include_router(api_router)
