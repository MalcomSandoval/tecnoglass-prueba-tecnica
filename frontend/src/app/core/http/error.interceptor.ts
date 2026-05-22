import { HttpInterceptorFn, HttpErrorResponse } from '@angular/common/http';
import { catchError, throwError } from 'rxjs';

export const errorInterceptor: HttpInterceptorFn = (req, next) =>
  next(req).pipe(
    catchError((err: HttpErrorResponse) => {
      const msg = err.error?.detail || err.message || 'Error de servidor';
      console.error('[GlassFlow]', msg);
      return throwError(() => err);
    })
  );
