import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatButtonModule } from '@angular/material/button';
import { ApiService } from '../../shared/services/api.service';

const STATIONS = [
  { id: 1, name: 'Corte' },
  { id: 2, name: 'Pulido' },
  { id: 3, name: 'Ensamblaje' },
  { id: 4, name: 'Inspección' },
];

@Component({
  selector: 'gf-scan-qr',
  standalone: true,
  imports: [
    ReactiveFormsModule,
    MatCardModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatButtonModule,
  ],
  template: `
    <h2>Escanear QR — Mover Estación</h2>
    <mat-card>
      <form [formGroup]="form" (ngSubmit)="submit()">
        <mat-form-field appearance="outline" class="full">
          <mat-label>Seleccionar Ventana del Lote</mat-label>
          <mat-select formControlName="window_serial_select">
            @for (w of windows(); track w.id) {
              <mat-option [value]="w.serial_number">
                {{ w.serial_number }} ({{ w.product_name }})
              </mat-option>
            }
          </mat-select>
          <mat-hint>O escribe el código manualmente abajo</mat-hint>
        </mat-form-field>

        <mat-form-field appearance="outline" class="full">
          <mat-label>Código QR / Serial</mat-label>
          <input matInput formControlName="qr_code_text" placeholder="WIN-..." />
        </mat-form-field>
        
        <mat-form-field appearance="outline" class="full">
          <mat-label>Estación destino</mat-label>
          <mat-select formControlName="target_station_id">
            @for (s of stations; track s.id) {
              <mat-option [value]="s.id">{{ s.name }}</mat-option>
            }
          </mat-select>
        </mat-form-field>
        <mat-form-field appearance="outline" class="full">
          <mat-label>Comentarios</mat-label>
          <input matInput formControlName="comments" />
        </mat-form-field>
        <button mat-flat-button color="accent">Registrar movimiento</button>
      </form>
      @if (result()) {
        <div class="result ok">
          <strong>Ventana actualizada</strong>
          <p>Estado: {{ result().status }} — {{ result().current_station_name || 'Sin estación' }}</p>
        </div>
      }
      @if (error()) {
        <div class="result err">{{ error() }}</div>
      }
    </mat-card>
  `,
  styles: [
    `
      mat-card { padding: 1.5rem; max-width: 500px; }
      .full { width: 100%; }
      .result { margin-top: 1rem; padding: 1rem; border-radius: 8px; }
      .ok { background: rgba(0, 200, 83, 0.15); }
      .err { background: rgba(239, 83, 80, 0.15); color: #ef5350; }
    `,
  ],
})
export class ScanQrComponent {
  private fb = inject(FormBuilder);
  private api = inject(ApiService);

  stations = STATIONS;
  windows = signal<any[]>([]);
  result = signal<any>(null);
  error = signal('');

  form = this.fb.group({
    window_serial_select: [''],
    qr_code_text: ['', Validators.required],
    target_station_id: [1, Validators.required],
    comments: [''],
  });

  constructor() {
    this.api.getAllWindows().subscribe(wins => this.windows.set(wins));
    
    // Sync select with input
    this.form.get('window_serial_select')?.valueChanges.subscribe(val => {
      if (val) this.form.patchValue({ qr_code_text: val });
    });
  }

  submit(): void {
    const v = this.form.getRawValue();
    console.log('[GlassFlow Scan] Enviando datos:', v);
    
    this.error.set('');
    this.result.set(null);
    
    this.api
      .scanWindow({
        qr_code_text: v.qr_code_text!,
        target_station_id: Number(v.target_station_id!),
        comments: v.comments || undefined,
      })
      .subscribe({
        next: (r) => {
          console.log('[GlassFlow Scan] Éxito:', r);
          this.result.set(r);
          this.form.patchValue({ qr_code_text: '', window_serial_select: '' });
        },
        error: (e) => {
          console.error('[GlassFlow Scan] Error:', e);
          this.error.set(e.error?.detail || 'Error de secuencia o QR inválido');
        },
      });
  }
}
