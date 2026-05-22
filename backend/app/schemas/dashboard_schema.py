from pydantic import BaseModel
from .batch_schema import WindowSnapshot


class DashboardSummary(BaseModel):
    active_batches: int
    completed_batches_today: int
    windows_in_process: int
    windows_completed: int
    delayed_windows: int


class StationMetric(BaseModel):
    station_id: int
    station_name: str
    sequence_order: int
    window_count: int


class BottleneckMetric(BaseModel):
    bottleneck_station: str | None
    window_count: int


class ActiveBatchProgress(BaseModel):
    id: int
    real_id: str | None = None
    batch_number: str
    total_windows: int
    status: str
    completed_windows: int
    progress_percent: float
    current_station: str | None = None
    windows: list["WindowSnapshot"] = []


class DashboardResponse(BaseModel):
    summary: DashboardSummary
    stations: list[StationMetric]
    bottleneck: BottleneckMetric
    active_batches: list[ActiveBatchProgress]
