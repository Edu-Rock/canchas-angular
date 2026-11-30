import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { catchError, throwError } from 'rxjs';
import { API_URL } from '../api.config';
import { AuthService } from '../services/auth.service';

/**
 * 1) Agrega "Authorization: Bearer <token>" a las peticiones hacia nuestra API.
 * 2) Si la API responde 401 (token vencido o inválido), cierra la sesión y manda al login.
 * No toca /api/auth/login (ahí todavía no hay token y su 401 lo maneja el formulario).
 */
export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const auth = inject(AuthService);
  const router = inject(Router);

  const esNuestraApi = req.url.startsWith(API_URL);
  const esLogin = req.url.startsWith(`${API_URL}/auth/`);
  const token = esNuestraApi && !esLogin ? auth.obtenerToken() : null;

  const peticion = token
    ? req.clone({ setHeaders: { Authorization: `Bearer ${token}` } })
    : req;

  return next(peticion).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse && error.status === 401 && esNuestraApi && !esLogin) {
        auth.logout();
        router.navigate(['/login'], { queryParams: { returnUrl: router.url } });
      }
      return throwError(() => error);
    })
  );
};
