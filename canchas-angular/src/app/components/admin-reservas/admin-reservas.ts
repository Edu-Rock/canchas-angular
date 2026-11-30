import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { ReservaService } from '../../services/reserva.service';
import { Reserva, ReservaRequest, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';

/** Listado de reservas (requiere JWT): cancelar (PUT estado CANCELADA) y eliminar con confirmación. */
@Component({
  selector: 'app-admin-reservas',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin-reservas.html',
  styleUrl: './admin-reservas.css'
})
export class AdminReservas implements OnInit {
  private readonly reservaService = inject(ReservaService);

  readonly reservas = signal<Reserva[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly successMessage = signal('');
  readonly confirmandoId = signal<number | null>(null);
  readonly procesandoId = signal<number | null>(null);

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

  cancelar(reserva: Reserva): void {
    const solicitud: ReservaRequest = {
      idCancha: reserva.idCancha,
      clienteNombre: reserva.clienteNombre,
      clienteTelefono: reserva.clienteTelefono,
      fechaReserva: reserva.fechaReserva,
      horaInicio: hhmm(reserva.horaInicio),
      horaFin: hhmm(reserva.horaFin),
      estadoReserva: 'CANCELADA'
    };
    this.limpiarMensajes();
    this.procesandoId.set(reserva.id);
    this.reservaService.actualizar(reserva.id, solicitud).subscribe({
      next: (actualizada) => {
        this.reservas.update((lista) => lista.map((r) => (r.id === actualizada.id ? actualizada : r)));
        this.successMessage.set(`Reserva #${reserva.id} cancelada. El horario quedó libre.`);
        this.procesandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cancelar la reserva.'));
        this.procesandoId.set(null);
      }
    });
  }

  pedirConfirmacion(id: number): void {
    this.limpiarMensajes();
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
        this.successMessage.set(`Reserva #${reserva.id} eliminada.`);
        this.confirmandoId.set(null);
        this.procesandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible eliminar la reserva.'));
        this.confirmandoId.set(null);
        this.procesandoId.set(null);
      }
    });
  }

  private limpiarMensajes(): void {
    this.errorMessage.set('');
    this.successMessage.set('');
  }
}
