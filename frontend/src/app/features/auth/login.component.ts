import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { AuthService } from '../../core/auth/auth.service';

@Component({
  selector: 'gf-login',
  standalone: true,
  imports: [
    ReactiveFormsModule,
    MatCardModule,
    MatFormFieldModule,
    MatInputModule,
    MatButtonModule,
    MatIconModule,
    MatProgressSpinnerModule,
  ],
  template: `
    <div class="login-page">
      <div class="login-bg"></div>

      <mat-card class="login-card">
        <div class="login-header">
          <div class="logo-badge">
            <mat-icon>precision_manufacturing</mat-icon>
          </div>
          <h1>GlassFlow MES</h1>
          <p class="subtitle">Tecnoglass — Trazabilidad Industrial</p>
        </div>

        <form class="login-form" [formGroup]="form" (ngSubmit)="onSubmit()">
          <mat-form-field appearance="outline" subscriptSizing="dynamic">
            <mat-label>Correo electrónico</mat-label>
            <mat-icon matPrefix>email</mat-icon>
            <input
              matInput
              type="email"
              formControlName="username"
              autocomplete="email"
              placeholder="admin@tecnoglass.com"
            />
            <mat-hint>Usuario registrado en Supabase Auth</mat-hint>
            @if (form.get('username')?.invalid && form.get('username')?.touched) {
              <mat-error>Usuario requerido</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline" subscriptSizing="dynamic">
            <mat-label>Contraseña</mat-label>
            <mat-icon matPrefix>lock</mat-icon>
            <input
              matInput
              type="password"
              formControlName="password"
              autocomplete="current-password"
            />
            @if (form.get('password')?.invalid && form.get('password')?.touched) {
              <mat-error>Contraseña requerida</mat-error>
            }
          </mat-form-field>

          @if (error()) {
            <div class="error-banner" role="alert">
              <mat-icon>error_outline</mat-icon>
              <span>{{ error() }}</span>
            </div>
          }

          <button
            mat-flat-button
            color="primary"
            type="submit"
            class="submit-btn"
            [disabled]="loading() || form.invalid"
          >
            @if (loading()) {
              <mat-spinner diameter="22"></mat-spinner>
              <span>Ingresando...</span>
            } @else {
              <mat-icon>login</mat-icon>
              <span>Ingresar</span>
            }
          </button>
        </form>

        <div class="demo-hint">
          <mat-icon>info_outline</mat-icon>
          <span>
            <strong>Supabase Auth:</strong> usa el correo y contraseña del Dashboard.
            En User Metadata agrega: role = Admin
          </span>
        </div>
      </mat-card>
    </div>
  `,
  styles: [
    `
      .login-page {
        position: relative;
        min-height: 100vh;
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 1.5rem;
        overflow: hidden;
      }

      .login-bg {
        position: absolute;
        inset: 0;
        background:
          radial-gradient(ellipse 80% 60% at 50% 0%, rgba(0, 172, 193, 0.18), transparent),
          radial-gradient(ellipse 60% 50% at 100% 100%, rgba(13, 71, 161, 0.2), transparent),
          var(--gf-bg);
        z-index: 0;
      }

      .login-card {
        position: relative;
        z-index: 1;
        width: 100%;
        max-width: 420px;
        padding: 2.5rem 2rem 2rem !important;
        box-shadow: 0 24px 48px rgba(0, 0, 0, 0.45) !important;
      }

      .login-header {
        text-align: center;
        margin-bottom: 2rem;
      }

      .logo-badge {
        width: 64px;
        height: 64px;
        margin: 0 auto 1rem;
        border-radius: 16px;
        background: linear-gradient(135deg, var(--gf-accent), #00838f);
        display: flex;
        align-items: center;
        justify-content: center;
        box-shadow: 0 8px 24px rgba(0, 172, 193, 0.35);

        mat-icon {
          font-size: 36px;
          width: 36px;
          height: 36px;
          color: #fff;
        }
      }

      h1 {
        margin: 0 0 0.35rem;
        font-size: 1.75rem;
        font-weight: 700;
        color: var(--gf-text);
        letter-spacing: -0.02em;
      }

      .subtitle {
        margin: 0;
        font-size: 0.9rem;
        color: var(--gf-muted);
      }

      .login-form {
        display: flex;
        flex-direction: column;
        gap: 0.25rem;
      }

      .login-form mat-form-field {
        width: 100%;
      }

      .login-form mat-icon[matPrefix] {
        margin-right: 8px;
        color: var(--gf-muted);
      }

      .error-banner {
        display: flex;
        align-items: center;
        gap: 0.5rem;
        padding: 0.75rem 1rem;
        margin: 0.5rem 0 0.75rem;
        border-radius: 8px;
        background: rgba(239, 83, 80, 0.12);
        border: 1px solid rgba(239, 83, 80, 0.35);
        color: #ff8a80;
        font-size: 0.875rem;

        mat-icon {
          font-size: 20px;
          width: 20px;
          height: 20px;
          flex-shrink: 0;
        }
      }

      .submit-btn {
        width: 100%;
        height: 48px;
        margin-top: 0.75rem;
        font-size: 1rem;
        font-weight: 600;
        letter-spacing: 0.02em;
        border-radius: 8px !important;
        display: inline-flex !important;
        align-items: center;
        justify-content: center;
        gap: 0.5rem;

        mat-icon {
          font-size: 22px;
          width: 22px;
          height: 22px;
        }

        mat-spinner {
          display: inline-block;
        }

        ::ng-deep .mdc-button__label {
          display: inline-flex;
          align-items: center;
          gap: 0.5rem;
        }
      }

      .demo-hint {
        display: flex;
        align-items: flex-start;
        gap: 0.5rem;
        margin-top: 1.5rem;
        padding: 0.875rem 1rem;
        border-radius: 8px;
        background: rgba(255, 255, 255, 0.04);
        border: 1px solid var(--gf-border);
        font-size: 0.8rem;
        color: var(--gf-muted);
        line-height: 1.45;

        mat-icon {
          font-size: 18px;
          width: 18px;
          height: 18px;
          flex-shrink: 0;
          margin-top: 1px;
          color: var(--gf-accent);
        }

        code {
          padding: 0.1rem 0.35rem;
          border-radius: 4px;
          background: rgba(0, 172, 193, 0.15);
          color: var(--gf-accent);
          font-family: ui-monospace, monospace;
          font-size: 0.85em;
        }
      }
    `,
  ],
})
export class LoginComponent {
  private fb = inject(FormBuilder);
  private auth = inject(AuthService);
  private router = inject(Router);

  loading = signal(false);
  error = signal('');

  form = this.fb.group({
    username: ['admin@tecnoglass.com', [Validators.required, Validators.email]],
    password: ['', Validators.required],
  });

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    this.loading.set(true);
    this.error.set('');
    const { username, password } = this.form.getRawValue();
    this.auth.login(username!.trim(), password!).subscribe({
      next: () => this.router.navigate(['/dashboard']),
      error: (err) => {
        const detail = err.error?.detail;
        this.error.set(
          detail || 'Credenciales inválidas. Verifique usuario y contraseña.'
        );
        this.loading.set(false);
      },
      complete: () => this.loading.set(false),
    });
  }
}
