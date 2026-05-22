import { Component, OnInit, inject, signal } from '@angular/core';
import { MatCardModule } from '@angular/material/card';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatTableModule } from '@angular/material/table';
import { ApiService } from '../../shared/services/api.service';
import { DashboardData } from '../../shared/models/api.models';
import { MatExpansionModule } from '@angular/material/expansion';
import { MatSelectModule } from '@angular/material/select';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'gf-dashboard',
  standalone: true,
  imports: [MatCardModule, MatProgressBarModule, MatTableModule, MatExpansionModule, MatSelectModule, CommonModule],
  template: `
    <div class="dashboard-header">
       <h2><i class="stat-icon">📊</i> Panel de Control de Producción</h2>
       <p class="subtitle">Monitoreo en tiempo real — Planta Tecnoglass</p>
    </div>

    @if (data(); as d) {
      <div class="gf-kpi-grid">
        <div class="gf-kpi primary">
          <span class="kpi-label">Lotes activos</span>
          <div class="value">{{ d.summary.active_batches }}</div>
        </div>
        <div class="gf-kpi success">
          <span class="kpi-label">Completados hoy</span>
          <div class="value">{{ d.summary.completed_batches_today }}</div>
        </div>
        <div class="gf-kpi info">
          <span class="kpi-label">Ventanas en proceso</span>
          <div class="value">{{ d.summary.windows_in_process }}</div>
        </div>
        <div class="gf-kpi warning">
          <span class="kpi-label">Ventanas retrasadas</span>
          <div class="value">{{ d.summary.delayed_windows }}</div>
        </div>
      </div>

      <div class="grid-layout">
        <div class="left-col">
          <mat-card class="glass-card mb">
            <h3 class="card-title">🚀 Cuello de Botella</h3>
            <div class="bottleneck-info">
              <span class="station-badge">{{ d.bottleneck.bottleneck_station || 'Estable' }}</span>
              <span class="count-badge">{{ d.bottleneck.window_count }} unidades</span>
            </div>
          </mat-card>

          <mat-card class="glass-card">
            <h3 class="card-title">🚉 Ventanas por Estación</h3>
            <table mat-table [dataSource]="d.stations" class="full">
              <ng-container matColumnDef="name">
                <th mat-header-cell *matHeaderCellDef>Estación</th>
                <td mat-cell *matCellDef="let s"><b>{{ s.station_name }}</b></td>
              </ng-container>
              <ng-container matColumnDef="count">
                <th mat-header-cell *matHeaderCellDef>Carga</th>
                <td mat-cell *matCellDef="let s">
                   <div class="count-cell">
                     {{ s.window_count }}
                   </div>
                </td>
              </ng-container>
              <tr mat-header-row *matHeaderRowDef="['name', 'count']"></tr>
              <tr mat-row *matRowDef="let row; columns: ['name', 'count']"></tr>
            </table>
          </mat-card>
        </div>

        <div class="right-col">
          <mat-card class="glass-card">
            <h3 class="card-title">🏗️ Trazabilidad de Lotes Directa</h3>
            <mat-accordion class="batch-accordion">
              @for (b of d.active_batches; track b.id) {
                <mat-expansion-panel class="batch-panel">
                  <mat-expansion-panel-header>
                    <mat-panel-title>
                      <div class="batch-headline">
                        <b>{{ b.batch_number }}</b>
                        <span class="station-tag">{{ b.current_station }}</span>
                      </div>
                    </mat-panel-title>
                    <mat-panel-description>
                       <div class="progress-info">
                         <mat-progress-bar mode="determinate" [value]="b.progress_percent"></mat-progress-bar>
                         <span class="pct">{{ b.progress_percent }}%</span>
                       </div>
                       
                       <div class="dash-select" (click)="$event.stopPropagation()">
                         <mat-select [value]="b.current_station" (selectionChange)="updateStation(b, $event.value)" placeholder="Estado">
                            @for (st of stations; track st) {
                              <mat-option [value]="st">{{ st }}</mat-option>
                            }
                         </mat-select>
                       </div>
                    </mat-panel-description>
                  </mat-expansion-panel-header>

                  <div class="window-detail-list">
                    <p class="detail-header">Unidades del Lote ({{ b.windows?.length || 0 }})</p>
                    <div class="window-grid">
                      @for (w of b.windows; track w.id) {
                        <div class="window-item">
                          <span class="w-serial">{{ w.serial }}</span>
                          <span class="w-station">{{ w.station }}</span>
                          <span class="w-status" [class.done]="w.status === 'Completada'">
                            {{ w.status }}
                          </span>
                        </div>
                      }
                    </div>
                  </div>
                </mat-expansion-panel>
              }
            </mat-accordion>
          </mat-card>
        </div>
      </div>
    } @else {
      <div class="loading-state">
        <p>Sincronizando con Supabase...</p>
      </div>
    }
  `,
  styles: [
    `
      :host { display: block; padding: 2rem; background: #0f172a; min-height: 100vh; color: #f8fafc; }
      .dashboard-header { margin-bottom: 3rem; }
      h2 { font-size: 2rem; font-weight: 800; margin: 0; color: #fff; display: flex; align-items: center; gap: 0.75rem; }
      .stat-icon { filter: drop-shadow(0 0 10px rgba(59, 130, 246, 0.5)); }
      .subtitle { color: #94a3b8; margin-top: 0.5rem; font-size: 1.1rem; }
      
      .gf-kpi-grid {
        display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
        gap: 1.5rem; margin-bottom: 3rem;
      }
      .gf-kpi {
        padding: 1.75rem; border-radius: 20px; background: #1e293b; border: 1px solid rgba(255,255,255,0.05);
        box-shadow: 0 10px 15px -3px rgba(0, 0, 0, 0.1); display: flex; flex-direction: column; gap: 0.75rem;
        transition: transform 0.2s;
      }
      .gf-kpi:hover { transform: translateY(-4px); }
      .primary { border-top: 4px solid #3b82f6; }
      .success { border-top: 4px solid #10b981; }
      .info { border-top: 4px solid #06b6d4; }
      .warning { border-top: 4px solid #f59e0b; }
      
      .kpi-label { font-size: 0.8rem; font-weight: 700; color: #94a3b8; text-transform: uppercase; letter-spacing: 0.1em; }
      .value { font-size: 2.5rem; font-weight: 800; color: #fff; }

      .grid-layout { display: grid; grid-template-columns: 1fr 1.8fr; gap: 2rem; }
      .glass-card { background: #1e293b; border-radius: 20px; padding: 2rem; border: 1px solid rgba(255,255,255,0.05); box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1); }
      .card-title { font-size: 1.25rem; font-weight: 800; margin-bottom: 2rem; color: #fff; border-left: 4px solid #3b82f6; padding-left: 1rem; }
      .full { width: 100%; background: transparent !important; }
      
      ::ng-deep table.mat-mdc-table { background: transparent !important; }
      ::ng-deep .mat-mdc-header-cell { color: #64748b !important; font-weight: 700 !important; text-transform: uppercase; font-size: 0.75rem; letter-spacing: 0.05em; border-bottom: 1px solid rgba(255,255,255,0.05) !important; }
      ::ng-deep .mat-mdc-cell { color: #cbd5e1 !important; border-bottom: 1px solid rgba(255,255,255,0.03) !important; padding: 1rem 0 !important; }

      .bottleneck-info { display: flex; align-items: center; gap: 1.5rem; padding: 1rem; background: rgba(239, 68, 68, 0.1); border-radius: 12px; border: 1px solid rgba(239, 68, 68, 0.2); }
      .station-badge { padding: 0.6rem 1.2rem; background: #ef4444; color: #fff; border-radius: 10px; font-weight: 800; text-transform: uppercase; font-size: 0.8rem; }
      .count-badge { font-weight: 700; color: #f8fafc; font-size: 1.1rem; }

      .batch-accordion { display: flex; flex-direction: column; gap: 1rem; }
      .batch-panel { background: #0f172a !important; border: 1px solid rgba(255,255,255,0.05) !important; border-radius: 12px !important; margin-bottom: 0.5rem !important; }
      
      .batch-headline { display: flex; align-items: center; gap: 1rem; }
      .batch-headline b { color: #fff; }
      .station-tag { font-size: 0.7rem; background: rgba(59, 130, 246, 0.1); padding: 4px 10px; border-radius: 99px; color: #60a5fa; font-weight: 700; border: 1px solid rgba(59, 130, 246, 0.2); }
      
      .progress-info { display: flex; align-items: center; gap: 1.5rem; flex: 1; margin-right: 1.5rem; }
      mat-progress-bar { height: 10px; border-radius: 5px; background: #1e293b; }
      .pct { font-weight: 800; min-width: 50px; text-align: right; font-size: 1rem; color: #3b82f6; }

      .dash-select {
        background: rgba(15, 23, 42, 0.8);
        border: 1px solid rgba(59, 130, 246, 0.3);
        border-radius: 8px;
        padding: 0 10px;
        min-width: 120px;
      }
      ::ng-deep .dash-select .mat-mdc-select-value { color: #60a5fa !important; font-size: 0.8rem; font-weight: 700; }

      .window-detail-list { padding: 1.5rem; background: rgba(15, 23, 42, 0.6); border-radius: 12px; }
      .detail-header { font-weight: 800; font-size: 0.85rem; margin-bottom: 1.5rem; color: #94a3b8; text-transform: uppercase; letter-spacing: 0.05em; }
      .window-grid { display: flex; flex-direction: column; gap: 0.75rem; }
      .window-item {
        display: grid; grid-template-columns: 1.2fr 1fr 100px; padding: 1rem 1.5rem;
        background: #1e293b; border: 1px solid rgba(255,255,255,0.05); border-radius: 10px; font-size: 0.9rem;
        transition: border-color 0.2s;
      }
      .window-item:hover { border-color: rgba(59, 130, 246, 0.4); }
      .w-serial { font-weight: 700; color: #f8fafc; font-family: 'JetBrains Mono', monospace; }
      .w-station { color: #64748b; font-size: 0.85rem; }
      .w-status { text-align: right; color: #f59e0b; font-weight: 700; font-size: 0.85rem; }
      .w-status.done { color: #10b981; }

      .mb { margin-bottom: 2rem; }
      .loading-state { text-align: center; padding: 10rem; color: #64748b; font-size: 1.2rem; font-weight: 600; }

      @media (max-width: 1200px) {
        .grid-layout { grid-template-columns: 1fr; }
      }
    `,
  ],
})
export class DashboardComponent implements OnInit {
  private api = inject(ApiService);
  data = signal<DashboardData | null>(null);
  stations = ['Corte', 'Troquel', 'Ensamble', 'Empaque'];

  ngOnInit(): void {
    this.refresh();
    setInterval(() => this.refresh(), 15000);
  }

  refresh(): void {
    this.api.getDashboard().subscribe((d) => this.data.set(d));
  }

  updateStation(batch: any, stationName: string): void {
    const realId = batch.real_id || batch.id;
    this.api.updateBatchStation(realId, stationName).subscribe(() => {
      this.refresh();
    });
  }
}
