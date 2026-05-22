import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { environment } from '../../../environments/environment';
import { Batch, DashboardData, WindowScanPayload } from '../models/api.models';

@Injectable({ providedIn: 'root' })
export class ApiService {
  private base = environment.apiUrl;

  constructor(private http: HttpClient) {}

  getDashboard() {
    return this.http.get<DashboardData>(`${this.base}/dashboard/metrics`);
  }

  getBatches(status?: string) {
    const q = status ? `?status=${status}` : '';
    return this.http.get<Batch[]>(`${this.base}/batches${q}`);
  }

  createBatch(batch_number: string, total_windows: number) {
    return this.http.post<Batch>(`${this.base}/batches`, { batch_number, total_windows });
  }

  getBatch(id: number) {
    return this.http.get<Batch>(`${this.base}/batches/${id}`);
  }

  updateBatchStation(id: string, station: string) {
    return this.http.patch<Batch>(`${this.base}/batches/${id}/station?station_name=${station}`, {});
  }

  scanWindow(payload: WindowScanPayload) {
    return this.http.post(`${this.base}/windows/scan`, payload);
  }

  getAllWindows() {
    return this.http.get<any[]>(`${this.base}/windows`);
  }

  getWindowHistory(id: string) {
    return this.http.get(`${this.base}/windows/${id}/history`);
  }
}
