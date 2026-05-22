# pyrefly: ignore [missing-import]
from fastapi import APIRouter, Query

from app.api.deps import CurrentUser, SupervisorUser
from app.schemas.batch_schema import BatchCreate, BatchResponse, WindowSummary
from app.services.batch_service import BatchService

router = APIRouter(prefix="/batches", tags=["Producción - Lotes"])


@router.get("", response_model=list[BatchResponse])
def list_batches(status: str | None = Query(None), _user: CurrentUser = None):
    return BatchService().list_batches(status=status)


@router.post("", response_model=BatchResponse, status_code=201)
def create_batch(data: BatchCreate, user: SupervisorUser):
    return BatchService().create_batch(data, user)


@router.get("/{batch_id}", response_model=BatchResponse)
def get_batch(batch_id: int, _user: CurrentUser = None):
    return BatchService().get_batch(batch_id)


@router.get("/{batch_id}/windows", response_model=list[WindowSummary])
def get_batch_windows(batch_id: int, _user: CurrentUser = None):
    return BatchService().get_batch_windows(batch_id)


@router.patch("/{batch_id}/station")
def update_batch_station(batch_id: str, station_name: str, user: SupervisorUser):
    return BatchService().update_batch_station(batch_id, station_name)
