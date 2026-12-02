import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { ReservaService } from '../../services/reserva.service';
import { EstadoReserva, Reserva, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';
import { ComprobantePago } from '../comprobante-pago/comprobante-pago';

/**
 * Listado de reservas (solo ADMIN): cancelar o reactivar (PATCH de estado), registrar el cobro en efectivo
 * de las pendientes y eliminar con confirmación. La columna "Pago" muestra si se pagó con Yape o en el recinto.
 */
@Component({
  selector: 'app-admin-reservas',
  standalone: true,
  imports: [RouterLink, ComprobantePago],
  templateUrl: './admin-reservas.html',
  styleUrl: './admin-reservas.css'
})
export class AdminReservas implements OnInit {
  private readonly reservaService = inject(ReservaService);
  private readonly toast = inject(ToastService);

  readonly reservas = signal<Reserva[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly confirmandoId = signal<number | null>(null);
  readonly procesandoId = signal<number | null>(null);
  /** Reserva cuyo comprobante de pago (recibo) está abierto. */
  readonly comprobanteId = signal<number | null>(null);

  protected readonly hhmm = hhmm;

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.loading.set(true);
    this.reservaService.listar().subscribe({
      next: (pagina) => {
        this.reservas.set(pagina.contenido);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar las reservas.'));
        this.loading.set(false);
      }
    });
  }

  /** PATCH: cancelar libera el horario. */
  cancelar(reserva: Reserva): void {
    this.cambiarEstado(reserva, 'CANCELADA', `Reserva #${reserva.id} cancelada`, 'El horario quedó libre.');
  }

  /** PATCH: reactivar una cancelada. El backend responde 409 si otro cliente ya tomó ese horario. */
  reactivar(reserva: Reserva): void {
    this.cambiarEstado(reserva, 'CONFIRMADA', `Reserva #${reserva.id} reactivada`,
      `${reserva.canchaNombre}, ${reserva.fechaReserva} ${hhmm(reserva.horaInicio)}–${hhmm(reserva.horaFin)}`);
  }

  private cambiarEstado(reserva: Reserva, estado: EstadoReserva, titulo: string, detalle: string): void {
    this.procesandoId.set(reserva.id);
    this.reservaService.cambiarEstado(reserva.id, estado).subscribe({
      next: (actualizada) => {
        this.reservas.update((lista) => lista.map((r) => (r.id === actualizada.id ? actualizada : r)));
        this.toast.exito(titulo, detalle);
        this.procesandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        const accion = estado === 'CANCELADA' ? 'cancelar' : 'reactivar';
        this.toast.error(`No se pudo ${accion} la reserva`, mensajeDeError(err, 'Intenta nuevamente.'));
        this.procesandoId.set(null);
      }
    });
  }

  /** POST /pago-efectivo: el cliente pagó en el recinto → CONFIRMADA con metodoPago EFECTIVO. */
  cobrarEfectivo(reserva: Reserva): void {
    this.procesandoId.set(reserva.id);
    this.reservaService.registrarPagoEfectivo(reserva.id).subscribe({
      next: (actualizada) => {
        this.reservas.update((lista) => lista.map((r) => (r.id === actualizada.id ? actualizada : r)));
        this.toast.exito(`Reserva #${actualizada.id} cobrada en efectivo`, `S/ ${actualizada.totalPago} · ${actualizada.clienteNombre}`);
        this.procesandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo registrar el cobro', mensajeDeError(err, 'Intenta nuevamente.'));
        this.procesandoId.set(null);
      }
    });
  }

  /** Texto de la columna "Pago". */
  pago(r: Reserva): string {
    if (r.metodoPago === 'YAPE') return 'Yape';
    if (r.metodoPago === 'EFECTIVO') return 'Efectivo';
    if (r.estadoReserva === 'PENDIENTE') return 'Por cobrar';
    return '—';
  }

  pedirConfirmacion(id: number): void {
    this.confirmandoId.set(id);
  }

  cancelarEliminar(): void {
    this.confirmandoId.set(null);
  }

  eliminar(reserva: Reserva): void {
    this.procesandoId.set(reserva.id);
    this.reservaService.eliminar(reserva.id).subscribe({
      next: () => {
        this.reservas.update((lista) => lista.filter((r) => r.id !== reserva.id));
        this.toast.exito(`Reserva #${reserva.id} eliminada`);
        this.confirmandoId.set(null);
        this.procesandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo eliminar la reserva', mensajeDeError(err, 'Intenta nuevamente.'));
        this.confirmandoId.set(null);
        this.procesandoId.set(null);
      }
    });
  }
}