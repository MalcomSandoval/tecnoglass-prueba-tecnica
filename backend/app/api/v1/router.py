from fastapi import APIRouter

from app.api.v1.endpoints import auth, batches, dashboard, financial, windows

api_router = APIRouter()
api_router.include_router(auth.router)
api_router.include_router(batches.router)
api_router.include_router(windows.router)
api_router.include_router(dashboard.router)
api_router.include_router(financial.router)
