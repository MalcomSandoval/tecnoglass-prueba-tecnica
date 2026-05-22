import datetime
import hashlib
from typing import Any
from uuid import UUID

from app.core.supabase_client import get_supabase_client


class SupabaseRepository:
    def __init__(self):
        self.client = get_supabase_client()

    def _table(self, name: str):
        return self.client.table(name)

    def list_all_windows(self) -> list[dict]:
        """Obtiene todas las ventanas para seleccionarlas en el escáner."""
        result = self._table("windows").select("*, batches(product)").execute()
        return result.data or []

    # --- Batches ---
    def create_batch_rpc(self, batch_number: str, total_windows: int, created_by: str | None) -> Any:
        try:
            result = self.client.rpc(
                "sp_create_batch",
                {
                    "p_batch_number": batch_number,
                    "p_total_windows": total_windows,
                    "p_created_by": created_by,
                },
            ).execute()
            return result.data
        except Exception:
            # Fallback: Inserción directa en la tabla actual del usuario
            res = self.client.table("batches").insert({
                "product": batch_number,
                "current_station": "Corte"
            }).execute()
            return res.data[0]["id"]

    def generate_windows_rpc(self, batch_id: Any) -> None:
        try:
            self.client.rpc("sp_generate_windows", {"p_batch_id": batch_id}).execute()
        except Exception:
            # Fallback: crear 3 ventanas reales usando el API de Supabase
            import uuid
            for _ in range(3):
                self.client.table("windows").insert({
                    "batch_id": batch_id,
                    "serial_number": f"WIN-{str(uuid.uuid4())[:6].upper()}"
                }).execute()

    def get_batch_progress_rpc(self, batch_id: Any) -> dict | None:
        try:
            result = self.client.rpc("sp_get_batch_progress", {"p_batch_id": batch_id}).execute()
            rows = result.data or []
            return rows[0] if rows else None
        except Exception:
            return None

    def list_batches(self, status: str | None = None) -> list[dict]:
        res_batches = self._table("batches").select("*").order("created_at", desc=True)
        if status:
            res_batches = res_batches.eq("status", status)
        batches = res_batches.execute().data or []
        
        res_windows = self._table("windows").select("*").execute()
        windows = res_windows.data or []

        stations_map = {
            "Corte": {"name": "Corte", "completed_ratio": 0.25},
            "Troquel": {"name": "Troquel", "completed_ratio": 0.50},
            "Ensamble": {"name": "Ensamble", "completed_ratio": 0.75},
            "Empaque": {"name": "Empaque", "completed_ratio": 1.0}
        }
        
        enriched_list = []
        for b in batches:
            b_id = b.get('id')
            c_station = b.get('current_station') or "Corte"
            b_windows = [w for w in windows if w.get('batch_id') == b_id]
            total_w = len(b_windows) or 10
            
            total_progress_sum = 0
            enriched_windows = []
            for w in b_windows:
                w_station = c_station # Fallback
                ratio = stations_map.get(w_station, {}).get("completed_ratio", 0.0)
                if w.get('status') == 'completed': ratio = 1.0
                total_progress_sum += ratio
                enriched_windows.append({
                    "id": w["id"],
                    "serial": w.get("serial_number", f"W-{str(w['id'])[:4]}"),
                    "status": "Completada" if ratio == 1.0 else "En Proceso",
                    "station": stations_map.get(w_station, {}).get("name", "Corte")
                })

            progress = round((total_progress_sum / total_w) * 100, 2) if total_w > 0 else 0
            safe_id = int(hashlib.md5(str(b_id).encode()).hexdigest(), 16) % 1000000 if isinstance(b_id, str) else b_id
            
            enriched_list.append({
                "id": safe_id,
                "real_id": str(b_id),
                "batch_number": b.get("product", f"Lote {safe_id}"),
                "total_windows": total_w,
                "status": "Completed" if progress >= 99.9 else ("InProgress" if progress > 0 else "Pending"),
                "completed_windows": int(total_w * (progress/100)),
                "progress_percent": float(progress),
                "current_station": stations_map.get(c_station, {}).get("name", "Corte"),
                "windows": enriched_windows
            })
        return enriched_list

    def get_batch(self, batch_id: int) -> dict | None:
        result = self._table("batches").select("*").eq("id", batch_id).execute()
        rows = result.data or []
        return rows[0] if rows else None

    # --- Windows ---
    def get_window_by_serial(self, serial_number: str) -> dict | None:
        """Busca una ventana por serial_number (esquema real de Supabase)."""
        result = self._table("windows").select("*").eq("serial_number", serial_number).execute()
        rows = result.data or []
        if not rows:
            return None
        w = rows[0]
        # Retornar un dict compatible con el esquema de la app
        b_id = w.get("batch_id")
        batch_product = None
        batch_station = "Corte"
        if b_id:
            b_res = self._table("batches").select("product, current_station").eq("id", b_id).execute()
            if b_res.data:
                batch_product = b_res.data[0].get("product")
                batch_station = b_res.data[0].get("current_station") or "Corte"
        station_map = {
            "Corte": "Corte", "Troquel": "Troquel", "Ensamble": "Ensamble", "Empaque": "Empaque"
        }
        safe_batch_id = 0
        if b_id:
            if isinstance(b_id, str):
                safe_batch_id = int(hashlib.md5(b_id.encode()).hexdigest(), 16) % 1000000
            else:
                safe_batch_id = b_id

        return {
            "id": w["id"],
            "real_id": w["id"],
            "qr_code_text": w.get("serial_number", ""),
            "serial_number": w.get("serial_number", ""),
            "status": w.get("status", "pending"),
            "batch_id": safe_batch_id,
            "real_batch_id": b_id,
            "batch_number": batch_product,
            "current_station": batch_station,
            "current_station_id": None,
            "current_station_name": station_map.get(batch_station, batch_station),
            "current_station_order": None,
        }

    def move_batch_station_direct(self, batch_id: str, station_name: str) -> bool:
        """Mueve el lote y TODAS sus ventanas a la nueva estación."""
        station_order = {
            "Corte": 1, "Troquel": 2, "Ensamble": 3, "Empaque": 4
        }
        station_id = station_order.get(station_name, 1)
        try:
            # 1. Actualizar estación del lote
            self._table("batches").update({"current_station": station_name}).eq("id", batch_id).execute()
            
            # 2. Propagar estación a TODAS las ventanas del lote
            if station_name == "Empaque":
                self._table("windows").update({
                    "status": "completed",
                    "current_station_id": station_id
                }).eq("batch_id", batch_id).execute()
                # Marcar lote como completado
                self._table("batches").update({"status": "Completed"}).eq("id", batch_id).execute()
            else:
                self._table("windows").update({
                    "status": "in_process",
                    "current_station_id": station_id
                }).eq("batch_id", batch_id).execute()
            return True
        except Exception as e:
            print(f"[ERROR] move_batch_station_direct: {e}")
            return False

    def move_window_rpc(
        self,
        window_id: UUID,
        target_station_id: int,
        operator_id: str,
        comments: str | None,
    ) -> tuple[int, str]:
        result = self.client.rpc(
            "sp_move_window_to_station",
            {
                "p_window_id": str(window_id),
                "p_target_station_id": target_station_id,
                "p_operator_id": operator_id,
                "p_comments": comments,
            },
        ).execute()
        row = (result.data or [{}])[0]
        return int(row.get("return_code", -1)), str(row.get("message", "Error"))

    def _enrich_window(self, w: dict) -> dict:
        batch_product = "Lote"
        b_id = w.get("batch_id")
        
        if b_id:
            try:
                b = self._table("batches").select("product").eq("id", b_id).execute()
                if b.data:
                    batch_product = b.data[0].get("product", "Lote")
            except:
                pass

        station_name, station_order = "Corte", 1
        # Fallback station name from batch if current_station_id is missing
        if not w.get("current_station_id"):
             try:
                st_res = self._table("batches").select("current_station").eq("id", b_id).execute()
                if st_res.data:
                    c_st = st_res.data[0].get("current_station", "Corte")
                    station_map = {
            "Corte": "Corte", "Troquel": "Troquel", "Ensamble": "Ensamble", "Empaque": "Empaque"
        }
                    station_name = station_map.get(c_st, c_st)
             except: pass

        safe_batch_id = 0
        if b_id:
            if isinstance(b_id, str):
                safe_batch_id = int(hashlib.md5(b_id.encode()).hexdigest(), 16) % 1000000
            else:
                safe_batch_id = b_id

        return {
            "id": w["id"],
            "qr_code_text": w.get("serial_number", w.get("qr_code_text", "")),
            "status": w.get("status", "pending"),
            "batch_id": safe_batch_id,
            "batch_number": batch_product,
            "current_station_id": w.get("current_station_id"),
            "current_station_name": station_name,
            "current_station_order": station_order,
        }

    def get_window_by_qr(self, qr_code_text: str) -> dict | None:
        try:
            result = self._table("windows").select("*").eq("qr_code_text", qr_code_text).execute()
            rows = result.data or []
            return self._enrich_window(rows[0]) if rows else None
        except Exception:
            # Fallback a serial_number si qr_code_text no existe
            return self.get_window_by_serial(qr_code_text)

    def get_window(self, window_id: UUID) -> dict | None:
        result = self._table("windows").select("*").eq("id", str(window_id)).execute()
        rows = result.data or []
        return self._enrich_window(rows[0]) if rows else None

    def get_window_history(self, window_id: UUID) -> tuple[dict | None, list[dict]]:
        window = self.get_window(window_id)
        if not window:
            return None, []

        trace = (
            self._table("window_traceability")
            .select("*")
            .eq("window_id", str(window_id))
            .order("moved_at")
            .execute()
        )
        history = []
        for t in trace.data or []:
            from_name = to_name = None
            if t.get("from_station_id"):
                fs = self._table("stations").select("name").eq("id", t["from_station_id"]).execute()
                from_name = fs.data[0]["name"] if fs.data else None
            ts = self._table("stations").select("name").eq("id", t["to_station_id"]).execute()
            to_name = ts.data[0]["name"] if ts.data else "?"
            history.append(
                {
                    "id": t["id"],
                    "from_station": from_name,
                    "to_station": to_name,
                    "operator_name": "Operador",
                    "action": t["action"],
                    "moved_at": t["moved_at"],
                    "comments": t.get("comments"),
                }
            )
        return window, history

    def list_windows_by_batch(self, batch_id: int) -> list[dict]:
        result = self._table("windows").select("*").eq("batch_id", batch_id).execute()
        return [
            {
                "id": w["id"],
                "qr_code_text": w.get("serial_number", w.get("qr_code_text", "")),
                "status": w["status"],
                "current_station_name": self._enrich_window(w)["current_station_name"],
            }
            for w in (result.data or [])
        ]

    def get_dashboard_metrics(self) -> dict[str, Any]:
        try:
            result = self.client.rpc("sp_get_dashboard_metrics").execute()
            if result.data: return result.data
        except: pass

        try:
            b_res = self.client.table("batches").select("*").execute()
            w_res = self.client.table("windows").select("*").execute()
            batches = b_res.data or []
            windows = w_res.data or []
        except:
            batches, windows = [], []

        now = datetime.datetime.now(datetime.timezone.utc)
        
        stations_map = {
            "Corte": {"id": 1, "name": "Corte", "count": 0, "completed_ratio": 0.25},
            "Troquel": {"id": 2, "name": "Troquel", "count": 0, "completed_ratio": 0.50},
            "Ensamble": {"id": 3, "name": "Ensamble", "count": 0, "completed_ratio": 0.75},
            "Empaque": {"id": 4, "name": "Empaque", "count": 0, "completed_ratio": 1.0}
        }

        active_b, completed_today, delayed_windows = 0, 0, 0
        w_in_proc, w_comp = 0, 0
        batch_list = []
        import hashlib

        for b in batches:
            b_id = b.get('id')
            c_station = b.get('current_station') or "Corte"
            b_windows = [w for w in windows if w.get('batch_id') == b_id]
            total_w = len(b_windows) or 10
            
            # Calculate real progress per window
            total_progress_sum = 0
            enriched_windows = []

            for w in b_windows:
                # Las ventanas heredan la estación del lote padre
                w_station = c_station
                
                ratio = stations_map.get(w_station, {}).get("completed_ratio", 0.0)
                if w.get('status') == 'completed' or w_station == "Empaque":
                    ratio = 1.0
                
                total_progress_sum += ratio
                
                enriched_windows.append({
                    "id": w["id"],
                    "serial": w.get("serial_number", f"W-{str(w['id'])[:4]}"),
                    "status": "Completada" if ratio == 1.0 else "En Proceso",
                    "station": stations_map.get(w_station, {}).get("name", "Corte")
                })

            progress = round((total_progress_sum / total_w) * 100, 2) if total_w > 0 else 0
            
            is_completed = (progress >= 99.9 or str(b.get('status')).lower() == 'completed')
            if not is_completed:
                active_b += 1
            else:
                completed_today += 1

            # Stats
            comp_w = int(total_w * (progress / 100))
            in_proc_w = total_w - comp_w
            w_comp += comp_w
            w_in_proc += in_proc_w
            
            if c_station in stations_map and not is_completed:
                stations_map[c_station]["count"] += in_proc_w

            c_at = b.get('created_at')
            if c_at and not is_completed:
                try:
                    dt = datetime.datetime.fromisoformat(c_at.replace("Z", "+00:00"))
                    if (now - dt).total_seconds() > 86400:
                        delayed_windows += in_proc_w
                except: pass

            safe_id = int(hashlib.md5(str(b_id).encode()).hexdigest(), 16) % 1000000 if isinstance(b_id, str) else b_id
            
            batch_list.append({
                "id": safe_id,
                "real_id": str(b_id),
                "batch_number": b.get("product", f"Lote {safe_id}"),
                "total_windows": total_w,
                "status": "Completed" if is_completed else ("InProcess" if progress > 0 else "Pending"),
                "completed_windows": comp_w,
                "progress_percent": float(progress),
                "current_station": stations_map.get(c_station, {}).get("name", "Corte"),
                "windows": enriched_windows
            })

        st_list = [{"station_id": v["id"], "station_name": v["name"], "sequence_order": v["id"], "window_count": v["count"]} for v in stations_map.values()]
        bottleneck = max(st_list, key=lambda x: x["window_count"]) if st_list else None

        return {
            "summary": {
                "active_batches": active_b,
                "completed_batches_today": completed_today,
                "windows_in_process": w_in_proc,
                "windows_completed": w_comp,
                "delayed_windows": delayed_windows
            },
            "stations": st_list,
            "bottleneck": {"bottleneck_station": bottleneck["station_name"] if bottleneck and bottleneck["window_count"] > 0 else None, "window_count": bottleneck["window_count"] if bottleneck else 0},
            "active_batches": batch_list
        }

    # --- Financial ---
    def get_portfolio_summary(self) -> list[dict]:
        result = self.client.rpc("sp_resumen_cartera_clientes").execute()
        return result.data or []
