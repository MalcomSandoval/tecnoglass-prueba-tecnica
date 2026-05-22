from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class BatchCreate(BaseModel):
    batch_number: str = Field(..., min_length=3, max_length=50)
    total_windows: int = Field(..., ge=1, le=10000)


class BatchResponse(BaseModel):
    id: int
    real_id: str | None = None
    batch_number: str
    total_windows: int
    status: str
    created_at: datetime | None = None
    completed_windows: int = 0
    progress_percent: float = 0.0
    current_station: str | None = None
    windows: list["WindowSnapshot"] = []

    class Config:
        from_attributes = True


class WindowSnapshot(BaseModel):
    id: UUID | str
    serial: str
    status: str
    station: str

    class Config:
        from_attributes = True


class WindowSummary(BaseModel):
    id: UUID
    qr_code_text: str
    status: str
    current_station_name: str | None = None

    class Config:
        from_attributes = True
