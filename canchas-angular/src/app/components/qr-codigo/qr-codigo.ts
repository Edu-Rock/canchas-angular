import { Component, computed, input } from '@angular/core';
import { create } from 'qrcode';

/** Margen blanco alrededor del código (en módulos): los lectores lo necesitan para reconocerlo. */
const MARGEN = 2;

/**
 * Código QR dibujado como SVG con la librería "qrcode" (solo calcula los cuadritos; no usa canvas ni innerHTML).
 * Uso: <app-qr-codigo [texto]="url" etiqueta="QR de la reserva CG-7KX9M2" [tamanio]="140" />
 */
@Component({
  selector: 'app-qr-codigo',
  standalone: true,
  template: `
    <svg
      class="qr"
      role="img"
      [attr.aria-label]="etiqueta()"
      [attr.width]="tamanio()"
      [attr.height]="tamanio()"
      [attr.viewBox]="'0 0 ' + qr().lado + ' ' + qr().lado"
      shape-rendering="crispEdges"
    >
      <rect [attr.width]="qr().lado" [attr.height]="qr().lado" fill="#ffffff" />
      <path [attr.d]="qr().ruta" fill="#111827" />
    </svg>
  `,
  styles: `
    :host { display: inline-block; line-height: 0; }
  `
})
export class QrCodigo {
  readonly texto = input.required<string>();
  readonly etiqueta = input('Código QR');
  /** Ancho y alto en píxeles. */
  readonly tamanio = input(140);

  /** Un cuadrito de 1x1 por cada módulo oscuro, todos en un solo <path>. */
  readonly qr = computed(() => {
    const modulos = create(this.texto(), { errorCorrectionLevel: 'M' }).modules;
    let ruta = '';
    for (let fila = 0; fila < modulos.size; fila++) {
      for (let col = 0; col < modulos.size; col++) {
        if (modulos.get(fila, col)) {
          ruta += `M${col + MARGEN} ${fila + MARGEN}h1v1h-1z`;
        }
      }
    }
    return { lado: modulos.size + MARGEN * 2, ruta };
  });
}
