import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { catchError, throwError } from 'rxjs';
import { API_URL } from '../api.config';
import { AuthService } from '../services/auth.service';
import { ToastService } from '../services/toast.service';

/**
 * 1) Agrega "Authorization: Bearer <token>" a las peticiones hacia nuestra API.
 * 2) Si la API responde 401 (token vencido o inválido), cierra la sesión y manda al login.
 * 3) Si responde 403 (la cuenta no tiene permiso, p. ej. un CLIENTE en una ruta de ADMIN), avisa con un toast.
 * No toca /api/auth/login (ahí todavía no hay token y su 401 lo maneja el formulario).
 */
export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const auth = inject(AuthService);
  const router = inject(Router);
  const toast = inject(ToastService);

  const esNuestraApi = req.url.startsWith(API_URL);
  const esLogin = req.url.startsWith(`${API_URL}/auth/`);
  const token = esNuestraApi && !esLogin ? auth.obtenerToken() : null;

  const peticion = token
    ? req.clone({ setHeaders: { Authorization: `Bearer ${token}` } })
    : req;

  return next(peticion).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse && error.status === 0 && esNuestraApi) {
        toast.error('Sin conexión con el servidor', 'Verifica que el backend esté encendido e intenta de nuevo.');
      }
      if (error instanceof HttpErrorResponse && error.status === 401 && esNuestraApi && !esLogin) {
        auth.logout();
        toast.advertencia('Tu sesión expiró', 'Inicia sesión de nuevo para continuar.');
        router.navigate(['/login'], { queryParams: { returnUrl: router.url } });
      }
      if (error instanceof HttpErrorResponse && error.status === 403 && esNuestraApi) {
        toast.advertencia('No tienes permiso para esta acción',
          'Si eres administrador, cierra sesión y vuelve a entrar.');
      }
      return throwError(() => error);
    })
  );
};