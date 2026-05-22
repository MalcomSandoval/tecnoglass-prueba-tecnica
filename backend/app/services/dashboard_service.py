from app.repositories.supabase_repo import SupabaseRepository
from app.schemas.dashboard_schema import DashboardResponse


class DashboardService:
    def __init__(self):
        self.repo = SupabaseRepository()

    def get_metrics(self) -> DashboardResponse:
        data = self.repo.get_dashboard_metrics()
        return DashboardResponse(**data)
