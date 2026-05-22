from datetime import datetime
from uuid import UUID

# pyrefly: ignore [missing-import]
from pydantic import BaseModel, Field


class WindowScanRequest(BaseModel):
    qr_code_text: str | None = Field(None, description="Código QR escaneado")
    window_id: UUID | None = Field(None, description="UUID de ventana")
    target_station_id: int = Field(..., ge=1, le=4)
    comments: str | None = Field(None, max_length=500)


class WindowResponse(BaseModel):
    id: UUID
    qr_code_text: str
    status: str
    batch_id: int
    batch_number: str | None = None
    current_station_id: int | None = None
    current_station_name: str | None = None
    current_station_order: int | None = None


class TraceEntry(BaseModel):
    id: int
    from_station: str | None
    to_station: str
    operator_name: str
    action: str
    moved_at: datetime
    comments: str | None = None


class WindowHistoryResponse(BaseModel):
    window: WindowResponse
    history: list[TraceEntry]
