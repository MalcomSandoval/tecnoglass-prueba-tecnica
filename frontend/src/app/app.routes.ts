import { Routes } from '@angular/router';
import { authGuard } from './core/auth/auth.guard';
import { roleGuard } from './core/auth/role.guard';

export const routes: Routes = [
  {
    path: 'login',
    loadComponent: () =>
      import('./features/auth/login.component').then((m) => m.LoginComponent),
  },
  {
    path: '',
    canActivate: [authGuard],
    loadComponent: () =>
      import('./core/layout/main-layout.component').then((m) => m.MainLayoutComponent),
    children: [
      { path: '', redirectTo: 'dashboard', pathMatch: 'full' },
      {
        path: 'dashboard',
        loadComponent: () =>
          import('./features/dashboard/dashboard.component').then(
            (m) => m.DashboardComponent
          ),
      },
      {
        path: 'batches',
        canActivate: [roleGuard(['Admin', 'Supervisor'])],
        loadComponent: () =>
          import('./features/batches/batch-list.component').then(
            (m) => m.BatchListComponent
          ),
      },
      {
        path: 'batches/new',
        canActivate: [roleGuard(['Admin', 'Supervisor'])],
        loadComponent: () =>
          import('./features/batches/batch-create.component').then(
            (m) => m.BatchCreateComponent
          ),
      },
      {
        path: 'scan',
        loadComponent: () =>
          import('./features/tracking/scan-qr.component').then(
            (m) => m.ScanQrComponent
          ),
      },
      {
        path: 'history/:id',
        loadComponent: () =>
          import('./features/tracking/window-history.component').then(
            (m) => m.WindowHistoryComponent
          ),
      },
    ],
  },
  { path: '**', redirectTo: 'dashboard' },
];
