import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { InscripcionService } from '../../services/inscripcion.service';
import { ToastService } from '../../services/toast.service';
import { NOMBRE_ESTADO_SOLICITUD, SolicitudInscripcion } from '../../models/inscripcion';
import { mensajeDeError } from '../../models/api-error';

/** "Mis inscripciones a campeonatos" (sección de la página Mis reservas). */
@Component({
  selector: 'app-mis-inscripciones',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './mis-inscripciones.html',
  styleUrl: './mis-inscripciones.css'
})
export class MisInscripciones implements OnInit {
  private readonly servicio = inject(InscripcionService);
  private readonly toast = inject(ToastService);

  readonly inscripciones = signal<SolicitudInscripcion[]>([]);
  protected readonly nombreEstado = NOMBRE_ESTADO_SOLICITUD;

  ngOnInit(): void {
    this.servicio.misInscripciones().subscribe({
      next: (lista) => this.inscripciones.set(lista),
      error: () => this.inscripciones.set([])
    });
  }

  retirar(s: SolicitudInscripcion): void {
    this.servicio.retirar(s.id).subscribe({
      next: (actualizada) => {
        this.inscripciones.update((lista) => lista.map((x) => (x.id === actualizada.id ? actualizada : x)));
        this.toast.info('Solicitud retirada', actualizada.nombreEquipo);
      },
      error: (err: HttpErrorResponse) => this.toast.error('No se pudo retirar', mensajeDeError(err, 'Intenta nuevamente.'))
    });
  }
}