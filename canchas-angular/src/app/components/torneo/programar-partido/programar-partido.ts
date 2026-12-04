import { Component, OnInit, computed, inject, input, output, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { CampeonatoService } from '../../../services/campeonato.service';
import { Partido, textoProgramacion } from '../../../models/campeonato';
import { Cancha } from '../../../models/cancha';
import { hoyISO } from '../../../models/reserva';
import { mensajeDeError } from '../../../models/api-error';

/**
 * Asigna cancha y horario a un partido (mejora 4). Al guardar, ese bloque queda "Ocupado por torneo"
 * en la disponibilidad pública y nadie más puede reservarlo: si ya estaba tomado, el backend responde 409.
 */
@Component({
  selector: 'app-programar-partido',
  standalone: true,
  templateUrl: './programar-partido.html',
  styleUrl: './programar-partido.css'
})
export class ProgramarPartido implements OnInit {
  private readonly servicio = inject(CampeonatoService);

  readonly partido = input.required<Partido>();
  readonly canchas = input<Cancha[]>([]);
  /** Fecha sugerida si el partido no tiene una (ej. inicio del campeonato). */
  readonly fechaSugerida = input<string | null>(null);
  readonly guardado = output<Partido>();
  readonly cancelar = output<void>();

  readonly hoy = hoyISO();
  /** 08:00 a 22:00 (el último partido termina a las 23:00, cierre del recinto). */
  readonly horas = Array.from({ length: 15 }, (_, i) => `${String(8 + i).padStart(2, '0')}:00`);

  readonly idCancha = signal(0);
  readonly fecha = signal('');
  readonly hora = signal('09:00');
  readonly duracion = signal(1);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');

  readonly disponibles = computed(() => this.canchas().filter((c) => c.estado === 'DISPONIBLE'));
  readonly horaFin = computed(() => `${String(Number(this.hora().slice(0, 2)) + this.duracion()).padStart(2, '0')}:00`);
  readonly actual = computed(() => textoProgramacion(this.partido()));

  ngOnInit(): void {
    const p = this.partido();
    this.idCancha.set(p.idCancha ?? this.disponibles()[0]?.id ?? 0);
    const sugerida = this.fechaSugerida();
    this.fecha.set(p.fecha ?? (sugerida && sugerida >= this.hoy ? sugerida : this.hoy));
    if (p.horaInicio) this.hora.set(p.horaInicio.slice(0, 5));
    if (p.horaInicio && p.horaFin) {
      this.duracion.set(Math.max(1, Number(p.horaFin.slice(0, 2)) - Number(p.horaInicio.slice(0, 2))));
    }
  }

  valor(evento: Event): string {
    return (evento.target as HTMLInputElement | HTMLSelectElement).value;
  }

  guardar(): void {
    if (!this.idCancha() || !this.fecha()) {
      this.errorMessage.set('Elige la cancha y la fecha.');
      return;
    }
    if (Number(this.horaFin().slice(0, 2)) > 23) {
      this.errorMessage.set('El partido debe terminar a más tardar a las 23:00.');
      return;
    }
    this.guardando.set(true);
    this.errorMessage.set('');
    this.servicio.programar(this.partido().id, {
      idCancha: this.idCancha(),
      fecha: this.fecha(),
      horaInicio: this.hora(),
      horaFin: this.horaFin()
    }).subscribe({
      next: (p) => {
        this.guardando.set(false);
        this.guardado.emit(p);
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        this.errorMessage.set(mensajeDeError(err, 'No se pudo programar el partido.'));
      }
    });
  }

  quitar(): void {
    this.guardando.set(true);
    this.errorMessage.set('');
    this.servicio.quitarProgramacion(this.partido().id).subscribe({
      next: (p) => {
        this.guardando.set(false);
        this.guardado.emit(p);
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        this.errorMessage.set(mensajeDeError(err, 'No se pudo quitar el horario.'));
      }
    });
  }
}
