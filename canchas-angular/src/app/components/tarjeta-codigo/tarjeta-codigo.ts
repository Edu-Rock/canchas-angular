import { Component, DOCUMENT, computed, inject, input } from '@angular/core';
import { QrCodigo } from '../qr-codigo/qr-codigo';
import { urlCheckIn } from '../../models/asistencia';

/**
 * Código de la reserva con su QR (va en el comprobante de pago).
 * El QR abre /admin/check-in?codigo=... : el encargado lo escanea con el celular del recinto
 * (con su sesión de administrador) y registra la llegada con un clic. También puede escribir el código.
 */
@Component({
  selector: 'app-tarjeta-codigo',
  standalone: true,
  imports: [QrCodigo],
  template: `
    <div class="tarjeta-codigo">
      <app-qr-codigo [texto]="url()" [etiqueta]="'QR de la reserva ' + codigo()" [tamanio]="tamanio()" />
      <div class="texto">
        <span>Código de reserva</span>
        <strong>{{ codigo() }}</strong>
        <small>Muéstralo al llegar: el recinto lo escanea o lo escribe para registrar tu asistencia.</small>
      </div>
    </div>
  `,
  styles: `
    .tarjeta-codigo { display: flex; gap: 14px; align-items: center; margin-top: 14px; padding: 12px;
      border: 1px dashed #94a3b8; border-radius: 10px; background: #f8fafc; }
    .texto { display: flex; flex-direction: column; gap: 2px; }
    .texto span { font-size: 0.8rem; color: #64748b; }
    .texto strong { font-family: ui-monospace, Consolas, monospace; font-size: 1.35rem; letter-spacing: 0.06em; color: #0f172a; }
    .texto small { color: #475569; max-width: 260px; }
  `
})
export class TarjetaCodigo {
  private readonly document = inject(DOCUMENT);

  readonly codigo = input.required<string>();
  readonly tamanio = input(112);

  readonly url = computed(() => urlCheckIn(this.document.location.origin, this.codigo()));
}
