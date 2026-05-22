import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { MatTableModule } from '@angular/material/table';
import { MatButtonModule } from '@angular/material/button';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { ApiService } from '../../shared/services/api.service';
import { Batch } from '../../shared/models/api.models';
import { MatExpansionModule } from '@angular/material/expansion';
import { MatSelectModule } from '@angular/material/select';
import { MatFormFieldModule } from '@angular/material/form-field';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'gf-batch-list',
  standalone: true,
  imports: [MatTableModule, MatButtonModule, MatProgressBarModule, RouterLink, MatExpansionModule, MatSelectModule, MatFormFieldModule, CommonModule],
  template: `
    <div class="header">
      <h2><i class="icon">📦</i> Historial de Lotes</h2>
      <a mat-flat-button color="primary" routerLink="/batches/new">+ Nuevo Lote</a>
    </div>

    <mat-accordion class="batch-accordion">
      @for (b of batches(); track b.id) {
        <mat-expansion-panel class="batch-panel">
          <mat-expansion-panel-header>
            <mat-panel-title>
              <div class="batch-title">
                <b>{{ b.batch_number }}</b>
                <span class="badge">{{ b.status }}</span>
              </div>
            </mat-panel-title>
            <mat-panel-description>
               <div class="progress-wrap">
                 <mat-progress-bar mode="determinate" [value]="b.progress_percent"></mat-progress-bar>
                 <span class="pct">{{ b.progress_percent }}%</span>
               </div>
               <div class="action-select" (click)="$event.stopPropagation()">
                 <mat-select [value]="b.current_station" (selectionChange)="updateStation(b, $event.value)" placeholder="Estación">
                    @for (st of stations; track st) {
                      <mat-option [value]="st">{{ st }}</mat-option>
                    }
                 </mat-select>
               </div>
            </mat-panel-description>
          </mat-expansion-panel-header>

          <div class="details">
            <div class="detail-row">
              <span><b>Estación Actual:</b> {{ b.current_station || 'Corte' }}</span>
              <span><b>Unidades totales:</b> {{ b.total_windows }}</span>
            </div>
            
            <div class="unit-list">
              <p class="section-title">Estatus por Unidad:</p>
              <div class="unit-grid">
                @for (w of b.windows; track w.id) {
                  <div class="unit-item">
                    <span class="u-serial">{{ w.serial }}</span>
                    <span class="u-station">{{ w.station }}</span>
                    <span class="u-status" [class.done]="w.status === 'Completada'">{{ w.status }}</span>
                  </div>
                }
              </div>
            </div>
          </div>
        </mat-expansion-panel>
      } @empty {
        <div class="empty">No hay lotes registrados todavía.</div>
      }
    </mat-accordion>
  `,
  styles: [
    `
      :host { display: block; padding: 2rem; background: #0f172a; min-height: 100vh; color: #f8fafc; }
      .header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 2.5rem; }
      h2 { font-size: 1.75rem; font-weight: 700; margin: 0; display: flex; align-items: center; gap: 0.75rem; }
      .icon { filter: drop-shadow(0 0 8px rgba(59, 130, 246, 0.5)); }
      
      .batch-accordion { display: flex; flex-direction: column; gap: 1rem; }
      
      .batch-panel {
        background: #1e293b !important;
        border: 1px solid rgba(255,255,255,0.05) !important;
        border-radius: 12px !important;
        overflow: hidden;
        transition: all 0.3s ease;
      }
      .batch-panel:hover { border-color: rgba(59, 130, 246, 0.3) !important; transform: translateY(-2px); }
      
      .batch-title { display: flex; align-items: center; gap: 1rem; }
      .batch-title b { color: #f8fafc; font-size: 1.1rem; }
      .badge { 
        font-size: 0.7rem; background: rgba(59, 130, 246, 0.1); color: #60a5fa; 
        padding: 4px 10px; border-radius: 99px; border: 1px solid rgba(59, 130, 246, 0.2);
        font-weight: 600; text-transform: uppercase;
      }
      
      .progress-wrap { display: flex; align-items: center; gap: 1.25rem; flex: 1; margin-right: 1.5rem; }
      mat-progress-bar { height: 10px; border-radius: 5px; background: #0f172a; }
      ::ng-deep .mat-mdc-progress-bar { --mdc-linear-progress-active-indicator-color: #3b82f6; }
      .pct { font-weight: 800; font-size: 0.95rem; min-width: 45px; text-align: right; color: #3b82f6; }

      .details { padding: 1.5rem; background: rgba(15, 23, 42, 0.4); border-radius: 12px; margin: 0 1rem 1rem; }
      .detail-row { display: flex; gap: 3rem; margin-bottom: 2rem; color: #94a3b8; font-size: 0.95rem; }
      .detail-row b { color: #f8fafc; margin-right: 0.5rem; }
      
      .unit-list { border-top: 1px solid rgba(255,255,255,0.05); padding-top: 1.5rem; }
      .section-title { font-weight: 700; font-size: 0.9rem; margin-bottom: 1.25rem; color: #94a3b8; letter-spacing: 0.05em; text-transform: uppercase; }
      
      .unit-grid { display: grid; gap: 0.75rem; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); }
      .unit-item { 
        display: grid; grid-template-columns: 1.2fr 1fr 100px; padding: 0.85rem 1.25rem;
        background: #0f172a; border-radius: 10px; border: 1px solid rgba(255,255,255,0.05);
        font-size: 0.9rem; align-items: center;
        transition: background 0.2s;
      }
      .unit-item:hover { background: #1e293b; border-color: rgba(255,255,255,0.1); }
      
      .u-serial { font-weight: 700; color: #f8fafc; font-family: 'JetBrains Mono', monospace; }
      .u-station { color: #64748b; font-size: 0.85rem; }
      .u-status { text-align: right; color: #f59e0b; font-weight: 600; font-size: 0.85rem; }
      .u-status.done { color: #10b981; }

      .empty { text-align: center; padding: 5rem; color: #64748b; font-style: italic; }
      
      .action-select {
        background: rgba(15, 23, 42, 0.8);
        border-radius: 8px;
        padding: 4px 12px;
        border: 1px solid rgba(255,255,255,0.1);
        min-width: 140px;
        transition: all 0.2s;
      }
      .action-select:hover { border-color: #3b82f6; }
      ::ng-deep .mat-mdc-select-value { color: #f8fafc !important; font-size: 0.85rem; font-weight: 600; }
      ::ng-deep .mat-mdc-select-arrow { color: #3b82f6 !important; }
    `,
  ],
})
export class BatchListComponent implements OnInit {
  private api = inject(ApiService);
  batches = signal<Batch[]>([]);
  stations = ['Corte', 'Troquel', 'Ensamble', 'Empaque'];

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.api.getBatches().subscribe((b) => this.batches.set(b));
  }

  updateStation(batch: any, stationName: string): void {
    const realId = batch.real_id || batch.id;
    this.api.updateBatchStation(realId, stationName).subscribe(() => {
      this.load();
    });
  }
}
