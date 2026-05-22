import { Component, OnInit, inject, signal } from '@angular/core';
import { DatePipe } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatListModule } from '@angular/material/list';
import { ApiService } from '../../shared/services/api.service';

@Component({
  selector: 'gf-window-history',
  standalone: true,
  imports: [MatCardModule, MatListModule, DatePipe],
  template: `
    <h2>Historial de Ventana</h2>
    @if (data(); as d) {
      <mat-card>
        <p><strong>QR:</strong> {{ d.window.qr_code_text }}</p>
        <p><strong>Estado:</strong> {{ d.window.status }}</p>
        <p><strong>Lote:</strong> {{ d.window.batch_number }}</p>
      </mat-card>
      <h3>Movimientos</h3>
      <mat-list>
        @for (h of d.history; track h.id) {
          <mat-list-item>
            {{ h.from_station || 'Inicio' }} → {{ h.to_station }}
            ({{ h.operator_name }}) — {{ h.moved_at | date:'short' }}
          </mat-list-item>
        }
      </mat-list>
    }
  `,
})
export class WindowHistoryComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private api = inject(ApiService);
  data = signal<any>(null);

  ngOnInit(): void {
    const id = this.route.snapshot.paramMap.get('id')!;
    this.api.getWindowHistory(id).subscribe((d) => this.data.set(d));
  }
}
