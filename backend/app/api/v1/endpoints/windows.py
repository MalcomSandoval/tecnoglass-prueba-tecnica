from uuid import UUID

# pyrefly: ignore [missing-import]
from fastapi import APIRouter

from app.api.deps import CurrentUser, OperatorUser
from app.schemas.window_schema import (
    WindowHistoryResponse,
    WindowResponse,
    WindowScanRequest,
)
from app.services.window_service import WindowService

router = APIRouter(prefix="/windows", tags=["Trazabilidad"])


@router.get("", response_model=list[dict])
def list_windows():
    return WindowService().list_all()


@router.get("/{window_id}", response_model=WindowResponse)
def get_window(window_id: UUID, _user: CurrentUser = None):
    return WindowService().get_window(window_id)


@router.get("/{window_id}/history", response_model=WindowHistoryResponse)
def get_window_history(window_id: UUID, _user: CurrentUser = None):
    return WindowService().get_history(window_id)


@router.post("/scan", response_model=WindowResponse)
def scan_window(data: WindowScanRequest, operator: OperatorUser):
    return WindowService().scan_and_move(data, operator)
