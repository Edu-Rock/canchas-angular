import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from '../services/auth.service';
import { ToastService } from '../services/toast.service';

/**
 * Protege las páginas de administración (/admin/...).
 * - Sin sesión → /login?returnUrl=<página pedida>.
 * - Con sesión de CLIENTE → vuelve al inicio con un aviso (el backend igual respondería 403).
 */
export const adminGuard: CanActivateFn = (_route, state) => {
  const auth = inject(AuthService);
  const router = inject(Router);

  if (!auth.obtenerToken()) {
    return router.createUrlTree(['/login'], { queryParams: { returnUrl: state.url } });
  }
  if (auth.esAdmin()) {
    return true;
  }
  inject(ToastService).advertencia('Solo para administradores', 'Tu cuenta puede reservar y ver "Mis reservas".');
  return router.createUrlTree(['/mis-reservas']);
};