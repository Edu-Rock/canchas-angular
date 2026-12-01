import { Component, OnInit, computed, inject, input, output, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { InscripcionService } from '../../services/inscripcion.service';
import { ToastService } from '../../services/toast.service';
import { NOMBRE_ESTADO_SOLICITUD, SolicitudInscripcion } from '../../models/inscripcion';
import { mensajeDeError } from '../../models/api-error';

/**
 * Solicitudes de inscripción en línea de un campeonato (en "Gestionar torneo", solo ADMIN).
 * Aprobar crea el equipo con sus jugadores; rechazar guarda un motivo que ve el cliente.
 */
@Component({
  selector: 'app-solicitudes-inscripcion',
  standalone: true,
  templateUrl: './solicitudes-inscripcion.html',
  styleUrl: './solicitudes-inscripcion.css'
})
export class SolicitudesInscripcion implements OnInit {
  private readonly servicio = inject(InscripcionService);
  private readonly toast = inject(ToastService);

  readonly idCampeonato = input.required<number>();
  /** Se emite al aprobar (el padre recarga la lista de equipos). */
  readonly aprobada = output<void>();

  readonly solicitudes = signal<SolicitudInscripcion[]>([]);
  readonly procesandoId = signal<number | null>(null);
  readonly verHistorial = signal(false);
  protected readonly nombreEstado = NOMBRE_ESTADO_SOLICITUD;

  readonly pendientes = computed(() => this.solicitudes().filter((s) => s.estado === 'PENDIENTE'));
  readonly historial = computed(() => this.solicitudes().filter((s) => s.estado !== 'PENDIENTE'));

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.servicio.solicitudes(this.idCampeonato()).subscribe({
      next: (lista) => this.solicitudes.set(lista),
      error: () => this.solicitudes.set([])
    });
  }

  aprobar(s: SolicitudInscripcion): void {
    this.procesandoId.set(s.id);
    this.servicio.aprobar(s.id).subscribe({
      next: (actualizada) => {
        this.reemplazar(actualizada);
        this.toast.exito(`${actualizada.nombreEquipo} inscrito`, `Solicitud de ${actualizada.delegado ?? actualizada.correo} aprobada.`);
        this.aprobada.emit();
      },
      error: (err: HttpErrorResponse) => {
        this.procesandoId.set(null);
        this.toast.error('No se pudo aprobar', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  rechazar(s: SolicitudInscripcion): void {
    const motivo = prompt(`Motivo del rechazo de "${s.nombreEquipo}" (opcional, lo verá el cliente):`);
    if (motivo === null) return;
    this.procesandoId.set(s.id);
    this.servicio.rechazar(s.id, motivo.trim() || null).subscribe({
      next: (actualizada) => {
        this.reemplazar(actualizada);
        this.toast.info('Solicitud rechazada', actualizada.nombreEquipo);
      },
      error: (err: HttpErrorResponse) => {
        this.procesandoId.set(null);
        this.toast.error('No se pudo rechazar', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  private reemplazar(actualizada: SolicitudInscripcion): void {
    this.procesandoId.set(null);
    this.solicitudes.update((lista) => lista.map((x) => (x.id === actualizada.id ? actualizada : x)));
  }
}