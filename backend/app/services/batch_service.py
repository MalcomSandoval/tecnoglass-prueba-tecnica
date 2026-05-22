from app.api.deps import CurrentUserBase
from app.core.exceptions import AppException, NotFoundException
from app.repositories.supabase_repo import SupabaseRepository
from app.schemas.batch_schema import BatchCreate, BatchResponse, WindowSummary


class BatchService:
    def __init__(self):
        self.repo = SupabaseRepository()

    def list_batches(self, status: str | None = None) -> list[BatchResponse]:
        batches = self.repo.list_batches(status=status)
        results = []
        for b in batches:
            progress = self.repo.get_batch_progress_rpc(b["id"])
            if not progress:
                windows = []
                try:
                    windows = self.repo.client.table("windows").select("*").eq("batch_id", b.get("id")).execute().data or []
                except: pass
                total = len(windows) or 10
                comp = len([w for w in windows if str(w.get("status")).lower() == "completed"])
                progress = {
                    "completed_windows": comp,
                    "total_windows": total,
                    "progress_percent": round((comp / total) * 100, 2) if total > 0 else 0
                }
            results.append(self._to_response({**b, **progress}))
        return results

    def create_batch(self, data: BatchCreate, user: CurrentUserBase) -> BatchResponse:
        # Validar si el nombre del lote ya existe (prevención de duplicados)
        existing = self.repo.list_batches()
        if any(b.get("product", "").lower() == data.batch_number.lower() for b in existing):
            raise AppException(f"Ya existe un lote con el nombre '{data.batch_number}'")
            
        try:
            batch_id = self.repo.create_batch_rpc(
                data.batch_number, data.total_windows, user.uid
            )
            self.repo.generate_windows_rpc(batch_id)
        except Exception as exc:
            raise AppException(str(exc)) from exc

        progress = self.repo.get_batch_progress_rpc(batch_id)
        if not progress: progress = {}
        return self._to_response({**{"id": batch_id, "product": data.batch_number, "total_windows": data.total_windows}, **progress})

    def get_batch(self, batch_id: int) -> BatchResponse:
        progress = self.repo.get_batch_progress_rpc(batch_id)
        if not progress:
            raise NotFoundException("Lote no encontrado")
        return self._to_response(progress)

    def get_batch_windows(self, batch_id: int) -> list[WindowSummary]:
        if not self.repo.get_batch(batch_id):
            raise NotFoundException("Lote no encontrado")
        windows = self.repo.list_windows_by_batch(batch_id)
        return [WindowSummary(**w) for w in windows]

    def update_batch_station(self, batch_id: str, station_name: str) -> dict:
        valid_stations = ["Corte", "Troquel", "Ensamble", "Empaque"]
        if station_name not in valid_stations:
            raise AppException(f"Estación inválida: {station_name}. Opciones: {valid_stations}")
        success = self.repo.move_batch_station_direct(batch_id, station_name)
        if not success:
            raise AppException("No se pudo actualizar la estación del lote")
        return {"message": "Estación actualizada", "batch_id": batch_id, "station": station_name}

    @staticmethod
    def _to_response(row: dict) -> BatchResponse:
        import hashlib
        
        b_id = row.get("id", 1)
        if isinstance(b_id, str):
            b_id = int(hashlib.md5(b_id.encode()).hexdigest(), 16) % 1000000

        # Determinar status a través de current_station
        c_station = row.get("current_station") or "Corte"
        
        ratio_map = {
            "Corte": 0.25, "Troquel": 0.50, "Ensamble": 0.75, "Empaque": 1.0
        }
        ratio = ratio_map.get(c_station, 0.0)
        
        total = int(row.get("total_windows") or 10)
        comp = int(total * ratio)
        pct = float(row.get("progress_percent") or round((comp / total) * 100, 2) if total > 0 else 0)

        raw_status = str(row.get("status", "Pending")).capitalize()
        if raw_status == "Created": raw_status = "Pending"
        elif raw_status == "Processing": raw_status = "InProgress"
        
        if pct == 100: raw_status = "Completed"
        elif pct > 0 and raw_status == "Pending": raw_status = "InProgress"

        mapped_station = c_station

        return BatchResponse(
            id=b_id,
            batch_number=row.get("batch_number") or row.get("product") or f"Lote-{b_id}",
            total_windows=total,
            status=raw_status,
            created_at=row.get("created_at"),
            completed_windows=comp,
            progress_percent=pct,
            current_station=mapped_station,
            windows=row.get("windows", [])
        )
