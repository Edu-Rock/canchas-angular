import { Component, inject, signal } from '@angular/core';
import { NavigationEnd, Router, RouterLink, RouterOutlet } from '@angular/router';
import { filter } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { AuthService } from './services/auth.service';
import { ToastService } from './services/toast.service';
import { GoogleIdentityService } from './services/google-identity.service';
import { ToastContainer } from './components/toast-container/toast-container';
import { BotonWhatsapp } from './components/boton-whatsapp/boton-whatsapp';
import { PiePagina } from './components/pie-pagina/pie-pagina';

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, RouterLink, ToastContainer, BotonWhatsapp, PiePagina],
  templateUrl: './app.html',
  styleUrl: './app.css'
})
export class App {
  protected readonly auth = inject(AuthService);
  private readonly router = inject(Router);
  private readonly toast = inject(ToastService);
  private readonly google = inject(GoogleIdentityService);

  /** Menú del celular (hamburguesa). En pantallas anchas el menú se ve siempre y esto no se usa. */
  readonly menuAbierto = signal(false);

  constructor() {
    // Al cambiar de página, el menú del celular se cierra solo
    this.router.events
      .pipe(filter((e) => e instanceof NavigationEnd), takeUntilDestroyed())
      .subscribe(() => this.menuAbierto.set(false));
  }

  alternarMenu(): void {
    this.menuAbierto.update((abierto) => !abierto);
  }

  cerrarMenu(): void {
    this.menuAbierto.set(false);
  }

  /** Un clic en un enlace del menú lo cierra (también si la ruta no cambia, ej. "Contacto"). */
  alClicEnMenu(evento: MouseEvent): void {
    if ((evento.target as HTMLElement).closest('a')) {
      this.cerrarMenu();
    }
  }

  cerrarSesion(): void {
    this.cerrarMenu();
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