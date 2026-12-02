import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { MisReservasService } from '../../services/mis-reservas.service';
import { AuthService } from '../../services/auth.service';
import { ToastService } from '../../services/toast.service';
import { Reserva, hhmm, hoyISO } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { PagoYape } from '../pago-yape/pago-yape';
import { MisInscripciones } from '../mis-inscripciones/mis-inscripciones';
import { ComprobantePago } from '../comprobante-pago/comprobante-pago';

/**
 * "Mis reservas" del cliente que entró con Google.
 * Próximas arriba (con botón Cancelar si aún no empiezan) e historial abajo.
 */
@Component({
  selector: 'app-mis-reservas',
  standalone: true,
  imports: [RouterLink, PagoYape, MisInscripciones, ComprobantePago],
  templateUrl: './mis-reservas.html',
  styleUrl: './mis-reservas.css'
})
export class MisReservas implements OnInit {
  private readonly servicio = inject(MisReservasService);
  private readonly toast = inject(ToastService);
  protected readonly auth = inject(AuthService);

  readonly reservas = signal<Reserva[]>([]);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');
  readonly cancelando = signal<number | null>(null);
  /** Reserva cuyo formulario de Yape está abierto. */
  readonly pagandoId = signal<number | null>(null);
  /** Reserva cuyo comprobante de pago (recibo) está abierto. */
  readonly comprobanteId = signal<number | null>(null);

  /** Activas que aún no empiezan, de la más cercana a la más lejana. */
  readonly proximas = computed(() =>
    this.reservas()
      .filter((r) => r.estadoReserva !== 'CANCELADA' && !this.yaEmpezo(r))
      .sort((a, b) => this.clave(a).localeCompare(this.clave(b)))
  );

  /** Pasadas o canceladas, de la más reciente a la más antigua. */
  readonly historial = computed(() =>
    this.reservas()
      .filter((r) => r.estadoReserva === 'CANCELADA' || this.yaEmpezo(r))
      .sort((a, b) => this.clave(b).localeCompare(this.clave(a)))
  );

  readonly totalPorPagar = computed(() =>
    this.proximas()
      .filter((r) => r.estadoReserva === 'PENDIENTE' && !r.metodoPago)
      .reduce((suma, r) => suma + r.totalPago, 0)
  );

  protected readonly hhmm = hhmm;

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.cargando.set(true);
    this.errorMessage.set('');
    this.servicio.listar().subscribe({
      next: (lista) => {
        this.reservas.set(lista);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.cargando.set(false);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar tus reservas.'));
      }
    });
  }

  cancelar(reserva: Reserva): void {
    if (!confirm(`¿Cancelar la reserva #${reserva.id} de ${reserva.canchaNombre} (${reserva.fechaReserva} ${hhmm(reserva.horaInicio)})?`)) {
      return;
    }
    this.cancelando.set(reserva.id);
    this.servicio.cancelar(reserva.id).subscribe({
      next: (actualizada) => {
        this.cancelando.set(null);
        this.reservas.update((lista) => lista.map((r) => (r.id === actualizada.id ? actualizada : r)));
        this.toast.info(`Reserva #${actualizada.id} cancelada`, 'El horario quedó libre para otros clientes.');
      },
      error: (err: HttpErrorResponse) => {
        this.cancelando.set(null);
        this.toast.error('No se pudo cancelar', mensajeDeError(err, 'Intenta nuevamente.'));
        this.cargar();
      }
    });
  }

  /** Pago con Yape aprobado: se reemplaza la reserva en la lista (ya CONFIRMADA). */
  alPagar(pagada: Reserva): void {
    this.pagandoId.set(null);
    this.reservas.update((lista) => lista.map((r) => (r.id === pagada.id ? pagada : r)));
  }

  /** Se puede pagar con Yape: pendiente y sin pago registrado. */
  sePuedePagar(r: Reserva): boolean {
    return r.estadoReserva === 'PENDIENTE' && !r.metodoPago;
  }

  /** Texto amigable del estado para el cliente. */
  etiqueta(r: Reserva): string {
    if (r.estadoReserva === 'CANCELADA') return 'Cancelada';
    if (r.metodoPago === 'YAPE') return 'Pagada con Yape';
    if (r.metodoPago === 'EFECTIVO') return 'Pagada en el recinto';
    return r.estadoReserva === 'PENDIENTE' ? 'Pendiente de pago' : 'Confirmada';
  }

  private yaEmpezo(r: Reserva): boolean {
    const hoy = hoyISO();
    if (r.fechaReserva !== hoy) return r.fechaReserva < hoy;
    const ahora = new Date();
    const actual = `${String(ahora.getHours()).padStart(2, '0')}:${String(ahora.getMinutes()).padStart(2, '0')}`;
    return hhmm(r.horaInicio) <= actual;
  }

  private clave(r: Reserva): string {
    return `${r.fechaReserva} ${hhmm(r.horaInicio)}`;
  }
}