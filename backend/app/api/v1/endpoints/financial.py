from fastapi import APIRouter

from app.api.deps import AdminUser
from app.services.financial_service import FinancialService

router = APIRouter(prefix="/financial", tags=["Análisis Financiero"])


@router.get("/portfolio-summary")
def portfolio_summary(_: AdminUser = None):
    return FinancialService().get_portfolio_summary()
