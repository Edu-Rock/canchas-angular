import { Component, ElementRef, afterNextRender, inject, output, signal, viewChild } from '@angular/core';
import { GoogleIdentityService } from '../../services/google-identity.service';

/**
 * Botón oficial "Continuar con Google". Emite el ID token cuando la persona elige su cuenta.
 * Si el script de Google no carga (sin Internet), muestra un aviso en lugar del botón.
 */
@Component({
  selector: 'app-boton-google',
  standalone: true,
  templateUrl: './boton-google.html',
  styleUrl: './boton-google.css'
})
export class BotonGoogle {
  private readonly google = inject(GoogleIdentityService);
  private readonly contenedor = viewChild.required<ElementRef<HTMLDivElement>>('contenedor');

  /** ID token de Google (se envía al backend para verificarlo). */
  readonly credencial = output<string>();
  readonly fallo = signal(false);

  constructor() {
    afterNextRender(() => {
      this.google
        .mostrarBoton(this.contenedor().nativeElement, (idToken) => this.credencial.emit(idToken))
        .catch(() => this.fallo.set(true));
    });
  }
}