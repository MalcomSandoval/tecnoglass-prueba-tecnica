import { Component, inject } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatSidenavModule } from '@angular/material/sidenav';
import { MatListModule } from '@angular/material/list';
import { AuthService } from '../auth/auth.service';

@Component({
  selector: 'gf-main-layout',
  standalone: true,
  imports: [
    RouterOutlet,
    RouterLink,
    RouterLinkActive,
    MatToolbarModule,
    MatButtonModule,
    MatIconModule,
    MatSidenavModule,
    MatListModule,
  ],
  template: `
    <mat-sidenav-container class="layout">
      <mat-sidenav mode="side" opened class="sidenav">
        <div class="brand">
          <mat-icon>precision_manufacturing</mat-icon>
          <span>GlassFlow MES</span>
        </div>
        <mat-nav-list>
          <a mat-list-item routerLink="/dashboard" routerLinkActive="active">Dashboard</a>
          @if (auth.hasRole(['Admin', 'Supervisor'])) {
            <a mat-list-item routerLink="/batches" routerLinkActive="active">Lotes</a>
            <a mat-list-item routerLink="/batches/new" routerLinkActive="active">Nuevo Lote</a>
          }
          <a mat-list-item routerLink="/scan" routerLinkActive="active">Escanear QR</a>
        </mat-nav-list>
        <div class="user-footer">
          <small>{{ auth.currentUser()?.full_name }} ({{ auth.userRole() }})</small>
          <button mat-button color="warn" (click)="auth.logout()">Salir</button>
        </div>
      </mat-sidenav>
      <mat-sidenav-content>
        <mat-toolbar color="primary">
          <span>Tecnoglass — Trazabilidad Industrial</span>
        </mat-toolbar>
        <main class="gf-page"><router-outlet /></main>
      </mat-sidenav-content>
    </mat-sidenav-container>
  `,
  styles: [
    `
      .layout { height: 100vh; }
      .sidenav { width: 240px; background: var(--gf-surface); }
      .brand {
        display: flex; align-items: center; gap: 8px;
        padding: 1rem; font-weight: 700; color: var(--gf-accent);
      }
      .active { background: rgba(0, 172, 193, 0.15) !important; }
      .user-footer {
        position: absolute; bottom: 0; padding: 1rem; width: 100%;
        border-top: 1px solid rgba(255,255,255,0.08);
      }
    `,
  ],
})
export class MainLayoutComponent {
  auth = inject(AuthService);
}
