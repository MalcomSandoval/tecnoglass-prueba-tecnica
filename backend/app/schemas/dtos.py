from pydantic import BaseModel, Field
from typing import Optional, List
from datetime import datetime
from uuid import UUID

"""
Data Transfer Objects (DTOs) usando Pydantic.
Estos esquemas validan que el JSON que llega de Angular sea correcto 
antes de tocar la base de datos (Ej. valida que el QR tenga un UUID real).
"""

# ==========================================
# DTOs de Autenticación
# ==========================================
class UserBase(BaseModel):
    username: str
    role: str

class Token(BaseModel):
    access_token: str
    token_type: str

class TokenData(BaseModel):
    username: Optional[str] = None
    role: Optional[str] = None

# ==========================================
# DTOs de Lotes (Batches)
# ==========================================
class BatchCreate(BaseModel):
    batch_number: str = Field(..., example="LOTE-5012")
    total_windows: int = Field(..., gt=0, example=100)

class BatchResponse(BaseModel):
    id: int
    batch_number: str
    total_windows: int
    status: str
    created_at: datetime

    class Config:
        from_attributes = True

# ==========================================
# DTOs de Trazabilidad (Scanner)
# ==========================================
class WindowScanRequest(BaseModel):
    window_id: UUID = Field(..., description="ID capturado del lector de Códigos QR")
    target_station_id: int = Field(..., description="Estación: 1(Corte), 2(Troquel), 3(Ensamble), 4(Empaque)")

class WindowHistoryResponse(BaseModel):
    from_station: Optional[str]
    to_station: str
    operator: str
    action: str
    moved_at: datetime

    class Config:
        from_attributes = True

# ==========================================
# DTOs del Dashboard (Métricas)
# ==========================================
class DashboardMetrics(BaseModel):
    active_batches: int
    windows_by_station: List[dict]
    total_windows: int
    completed_windows: int
