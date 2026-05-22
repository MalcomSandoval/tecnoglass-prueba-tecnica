import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { ApiService } from '../../shared/services/api.service';

@Component({
  selector: 'gf-batch-create',
  standalone: true,
  imports: [
    ReactiveFormsModule,
    MatCardModule,
    MatFormFieldModule,
    MatInputModule,
    MatButtonModule,
  ],
  template: `
    <h2>Crear Lote</h2>
    <mat-card>
      <form [formGroup]="form" (ngSubmit)="submit()">
        <mat-form-field appearance="outline" class="full">
          <mat-label>Número de lote</mat-label>
          <input matInput formControlName="batch_number" placeholder="LOT-2026-001" />
        </mat-form-field>
        <mat-form-field appearance="outline" class="full">
          <mat-label>Cantidad de ventanas</mat-label>
          <input matInput type="number" formControlName="total_windows" min="1" />
        </mat-form-field>
        @if (msg()) { <p>{{ msg() }}</p> }
        <button mat-flat-button color="primary" [disabled]="loading()">Crear y generar ventanas</button>
      </form>
    </mat-card>
  `,
  styles: [`.full { width: 100%; max-width: 400px; } mat-card { padding: 1.5rem; }`],
})
export class BatchCreateComponent {
  private fb = inject(FormBuilder);
  private api = inject(ApiService);
  private router = inject(Router);

  loading = signal(false);
  msg = signal('');

  form = this.fb.group({
    batch_number: ['', [Validators.required, Validators.minLength(3)]],
    total_windows: [10, [Validators.required, Validators.min(1), Validators.max(10000)]],
  });

  submit(): void {
    if (this.form.invalid) return;
    this.loading.set(true);
    const v = this.form.getRawValue();
    this.api.createBatch(v.batch_number!, v.total_windows!).subscribe({
      next: (b) => {
        this.msg.set(`Lote ${b.batch_number} creado con ${b.total_windows} ventanas.`);
        this.router.navigate(['/batches']);
      },
      error: (e) => {
        this.msg.set(e.error?.detail || 'Error al crear lote');
        this.loading.set(false);
      },
      complete: () => this.loading.set(false),
    });
  }
}
