import { Component, DOCUMENT, ElementRef, OnDestroy, OnInit, inject, input, output, signal, viewChild } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ComprobanteService } from '../../services/comprobante.service';
import { Comprobante } from '../../models/comprobante';
import { hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { RECINTO } from '../../recinto.config';
import { TarjetaCodigo } from '../tarjeta-codigo/tarjeta-codigo';

/**
 * Comprobante de pago (recibo) de una reserva pagada con Yape o en efectivo, en una ventana encima de la página.
 * "Imprimir / Guardar PDF" usa la impresión del navegador: ahí se elige la impresora o "Guardar como PDF".
 * - admin = false → GET /api/mis-reservas/{id}/comprobante (solo reservas propias)
 * - admin = true  → GET /api/reservas/{id}/comprobante
 */
@Component({
  selector: 'app-comprobante-pago',
  standalone: true,
  imports: [TarjetaCodigo],
  templateUrl: './comprobante-pago.html',
  styleUrl: './comprobante-pago.css',
  host: { '(document:keydown.escape)': 'cerrar.emit()' }
})
export class ComprobantePago implements OnInit, OnDestroy {
  private readonly servicio = inject(ComprobanteService);
  private readonly document = inject(DOCUMENT);

  readonly idReserva = input.required<number>();
  readonly admin = input(false);
  readonly cerrar = output<void>();

  readonly comprobante = signal<Comprobante | null>(null);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');

  private readonly hoja = viewChild<ElementRef<HTMLElement>>('hoja');
  private limpiarImpresion: (() => void) | null = null;

  protected readonly recinto = RECINTO;
  protected readonly hhmm = hhmm;

  ngOnInit(): void {
    const id = this.idReserva();
    const peticion = this.admin() ? this.servicio.deReserva(id) : this.servicio.deMiReserva(id);
    peticion.subscribe({
      next: (c) => {
        this.comprobante.set(c);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.cargando.set(false);
        this.errorMessage.set(mensajeDeError(err, 'No se pudo obtener el comprobante.'));
      }
    });
  }

  /**
   * Copia el recibo a una zona al final del <body> y manda a imprimir solo esa zona
   * (las reglas @media print están en styles.css). Al terminar se borra la copia.
   */
  imprimir(): void {
    const hoja = this.hoja()?.nativeElement;
    const ventana = this.document.defaultView;
    if (!hoja || !ventana) return;

    this.limpiarImpresion?.();
    const zona = this.document.createElement('div');
    zona.className = 'zona-impresion';
    zona.appendChild(hoja.cloneNode(true));
    this.document.body.appendChild(zona);
    this.document.body.classList.add('imprimiendo-comprobante');

    this.limpiarImpresion = () => {
      zona.remove();
      this.document.body.classList.remove('imprimiendo-comprobante');
      this.limpiarImpresion = null;
    };
    ventana.addEventListener('afterprint', () => this.limpiarImpresion?.(), { once: true });
    ventana.print();
  }

  ngOnDestroy(): void {
    this.limpiarImpresion?.();
  }

  /** "2026-12-05" → "05/12/2026" */
  fecha(iso: string): string {
    const [a, m, d] = iso.substring(0, 10).split('-');
    return `${d}/${m}/${a}`;
  }

  /** "2026-12-01T10:15:02" → "01/12/2026 10:15" */
  fechaHora(iso: string): string {
    return `${this.fecha(iso)} ${iso.substring(11, 16)}`;
  }

  soles(monto: number): string {
    return `S/ ${monto.toFixed(2)}`;
  }

  horas(h: number): string {
    return Number.isInteger(h) ? `${h}` : h.toFixed(1);
  }

  medio(c: Comprobante): string {
    return c.metodoPago === 'YAPE' ? 'Yape (Mercado Pago)' : 'Efectivo en el recinto';
  }
}