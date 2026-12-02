import { Component, computed, inject } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router } from '@angular/router';
import { filter, map } from 'rxjs';
import { enlaceWhatsapp, whatsappConfigurado } from '../../recinto.config';

/**
 * Botón flotante de WhatsApp (esquina inferior derecha) en las páginas públicas.
 * Abre un chat con el recinto y un mensaje ya escrito.
 * No aparece en el panel de administración ni si el número aún no se configuró.
 */
@Component({
  selector: 'app-boton-whatsapp',
  standalone: true,
  templateUrl: './boton-whatsapp.html',
  styleUrl: './boton-whatsapp.css'
})
export class BotonWhatsapp {
  private readonly router = inject(Router);

  private readonly url = toSignal(
    this.router.events.pipe(
      filter((e): e is NavigationEnd => e instanceof NavigationEnd),
      map((e) => e.urlAfterRedirects)
    ),
    { initialValue: this.router.url }
  );

  readonly visible = computed(() => whatsappConfigurado() && !this.url().startsWith('/admin'));
  readonly enlace = enlaceWhatsapp();
}
