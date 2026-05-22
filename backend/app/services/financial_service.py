from app.repositories.supabase_repo import SupabaseRepository


class FinancialService:
    def __init__(self):
        self.repo = SupabaseRepository()

    def get_portfolio_summary(self) -> list[dict]:
        rows = self.repo.get_portfolio_summary()
        return [
            {
                "cliente_id": r["cliente_id"],
                "total_facturas": r["total_facturas"],
                "facturas_vencidas": r["facturas_vencidas"],
                "porcentaje_mora": float(r["porcentaje_mora"]),
            }
            for r in rows
        ]
