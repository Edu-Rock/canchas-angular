import { Component, inject } from '@angular/core';
import { Router, RouterLink, RouterOutlet } from '@angular/router';
import { AuthService } from './services/auth.service';
import { ToastService } from './services/toast.service';
import { GoogleIdentityService } from './services/google-identity.service';
import { ToastContainer } from './components/toast-container/toast-container';
import { BotonWhatsapp } from './components/boton-whatsapp/boton-whatsapp';

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, RouterLink, ToastContainer, BotonWhatsapp],
  templateUrl: './app.html',
  styleUrl: './app.css'
})
export class App {
  protected readonly auth = inject(AuthService);
  private readonly router = inject(Router);
  private readonly toast = inject(ToastService);
  private readonly google = inject(GoogleIdentityService);

  cerrarSesion(): void {
    this.auth.logout();
    this.google.olvidarCuenta();
    this.toast.info('Sesión cerrada');
    this.router.navigateByUrl('/');
  }

  /** Iniciales para el avatar cuando la cuenta no tiene foto ("Ana Pérez" → "AP"). */
  iniciales(nombre: string | undefined): string {
    return (nombre ?? '?')
      .split(' ')
      .filter((parte) => parte.length > 0)
      .slice(0, 2)
      .map((parte) => parte[0].toUpperCase())
      .join('');
  }
}