from uuid import UUID

from app.api.deps import CurrentUserBase
from app.core.exceptions import AppException, NotFoundException, SequenceViolationException
from app.repositories.supabase_repo import SupabaseRepository
from app.schemas.window_schema import (
    TraceEntry,
    WindowHistoryResponse,
    WindowResponse,
    WindowScanRequest,
)


class WindowService:
    def __init__(self):
        self.repo = SupabaseRepository()

    def list_all(self) -> list[dict]:
        windows = self.repo.list_all_windows()
        return [
            {
                "id": w["id"],
                "serial_number": w.get("serial_number"),
                "product_name": w.get("batches", {}).get("product", "Lote"),
                "status": w.get("status")
            }
            for w in windows
        ]

    def get_window(self, window_id: UUID) -> WindowResponse:
        window = self.repo.get_window(window_id)
        if not window:
            raise NotFoundException("Ventana no encontrada")
        return WindowResponse(**window)

    def get_history(self, window_id: UUID) -> WindowHistoryResponse:
        window_data, history = self.repo.get_window_history(window_id)
        if not window_data:
            raise NotFoundException("Ventana no encontrada")
        return WindowHistoryResponse(
            window=WindowResponse(**window_data),
            history=[TraceEntry(**h) for h in history],
        )

    def scan_and_move(self, data: WindowScanRequest, operator: CurrentUserBase) -> WindowResponse:
        try:
            window_id = data.window_id
            qr_text = data.qr_code_text
            
            print(f"[DEBUG] Escaneando: window_id={window_id}, qr={qr_text}")
            
            found = None
            if window_id:
                found = self.repo.get_window(window_id)
            elif qr_text:
                found = self.repo.get_window_by_qr(qr_text)
                if not found:
                    found = self.repo.get_window_by_serial(qr_text)
            
            if not found:
                raise NotFoundException("Ventana o QR no encontrado")
            
            real_window_id = found.get("real_id") or found.get("id")
            batch_id = found.get("real_batch_id") or found.get("batch_id")

            # Mapeo de estaciones
            station_map = {1: "Corte", 2: "Troquel", 3: "Ensamble", 4: "Empaque"}
            target_name = station_map.get(data.target_station_id, "Corte")

            # Intentar primero por RPC
            try:
                print(f"[DEBUG] Intentando RPC para {real_window_id}")
                return_code, message = self.repo.move_window_rpc(
                    real_window_id, data.target_station_id, operator.uid, data.comments
                )
                if return_code == 0:
                    window_data, _ = self.repo.get_window_history(real_window_id)
                    return WindowResponse(**window_data)
                print(f"[DEBUG] RPC retornó {return_code}: {message}")
            except Exception as e:
                print(f"[DEBUG] RPC Falló: {str(e)}")

            # Fallback a movimiento directo de lote
            if batch_id:
                print(f"[DEBUG] Ejecutando fallback para lote {batch_id} -> {target_name}")
                success = self.repo.move_batch_station_direct(batch_id, target_name)
                if not success:
                    raise AppException("No se pudo actualizar la estación del lote")
            
            # Recargar ventana
            updated = self.repo.get_window_by_serial(found.get("serial_number") or qr_text)
            if not updated:
                updated = self.repo.get_window(real_window_id) or found
                
            print(f"[DEBUG] Movimiento exitoso, retornando respuesta")
            return WindowResponse(**updated)

        except Exception as e:
            import traceback
            traceback.print_exc()
            if isinstance(e, AppException):
                raise e
            raise AppException(f"Error interno: {str(e)}")
