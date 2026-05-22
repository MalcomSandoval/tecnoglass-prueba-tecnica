export interface Batch {
  id: number;
  real_id?: string;
  batch_number: string;
  total_windows: number;
  status: string;
  created_at?: string;
  completed_windows: number;
  progress_percent: number;
  current_station?: string;
  windows?: { id: string, serial: string, status: string, station: string }[];
}

export interface DashboardData {
  summary: {
    active_batches: number;
    completed_batches_today: number;
    windows_in_process: number;
    windows_completed: number;
    delayed_windows: number;
  };
  stations: { station_id: number; station_name: string; sequence_order: number; window_count: number }[];
  bottleneck: { bottleneck_station: string | null; window_count: number };
  active_batches: Batch[];
}

export interface WindowScanPayload {
  qr_code_text?: string;
  window_id?: string;
  target_station_id: number;
  comments?: string;
}
