from fastapi import APIRouter

from app.api.deps import CurrentUser
from app.schemas.dashboard_schema import DashboardResponse
from app.services.dashboard_service import DashboardService

router = APIRouter(prefix="/dashboard", tags=["Dashboard"])


@router.get("/metrics", response_model=DashboardResponse)
def get_dashboard_metrics(_user: CurrentUser = None):
    return DashboardService().get_metrics()
