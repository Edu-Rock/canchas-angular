import { Component, OnInit, computed, inject, input, output, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { AuthService } from '../../services/auth.service';
import { InscripcionService } from '../../services/inscripcion.service';
import { ToastService } from '../../services/toast.service';
import { Campeonato, MAX_EQUIPOS } from '../../models/campeonato';
import { NOMBRE_ESTADO_SOLICITUD, SolicitudInscripcion } from '../../models/inscripcion';
import { mensajeDeError } from '../../models/api-error';

/**
 * Bloque "Inscribe tu equipo" en la página pública de un campeonato con inscripciones abiertas.
 * - Sin sesión: invita a entrar con Google.
 * - Con Google: muestra el estado de su inscripción o el formulario (equipo, teléfono y jugadores).
 *   Según el modo del campeonato queda inscrito al instante (DIRECTA) o pendiente de aprobación.
 */
@Component({
  selector: 'app-inscripcion-campeonato',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './inscripcion-campeonato.html',
  styleUrl: './inscripcion-campeonato.css'
})
export class InscripcionCampeonato implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly servicio = inject(InscripcionService);
  private readonly toast = inject(ToastService);
  protected readonly auth = inject(AuthService);

  readonly campeonato = input.required<Campeonato>();
  readonly equiposInscritos = input(0);
  /** Se emite cuando un equipo quedó inscrito (para recargar la lista de equipos). */
  readonly equipoInscrito = output<void>();

  readonly misSolicitudes = signal<SolicitudInscripcion[]>([]);
  readonly mostrarForm = signal(false);
  readonly enviando = signal(false);
  readonly maxEquipos = MAX_EQUIPOS;
  protected readonly nombreEstado = NOMBRE_ESTADO_SOLICITUD;

  /** Solicitud más reciente de esta cuenta para este campeonato. */
  readonly miSolicitud = computed(() =>
    this.misSolicitudes().find((s) => s.idCampeonato === this.campeonato().id) ?? null
  );
  readonly activa = computed(() => {
    const s = this.miSolicitud();
    return s !== null && (s.estado === 'PENDIENTE' || s.estado === 'APROBADA');
  });
  readonly conGoogle = computed(() => this.auth.autenticado() && !!this.auth.usuario()?.email);
  readonly sinCupo = computed(() => this.equiposInscritos() >= MAX_EQUIPOS);
  readonly directa = computed(() => this.campeonato().modoInscripcion === 'DIRECTA');

  readonly form = this.fb.nonNullable.group({
    nombreEquipo: ['', [Validators.required, Validators.maxLength(100)]],
    telefono: ['', [Validators.required, Validators.maxLength(20), Validators.pattern(/^[0-9+ ]*$/)]],
    jugadores: this.fb.array([this.fila(), this.fila(), this.fila(), this.fila(), this.fila()])
  });

  get jugadores() {
    return this.form.controls.jugadores;
  }

  ngOnInit(): void {
    if (this.conGoogle()) {
      this.servicio.misInscripciones().subscribe({
        next: (lista) => this.misSolicitudes.set(lista),
        error: () => this.misSolicitudes.set([])
      });
    }
  }

  agregarJugador(): void {
    if (this.jugadores.length < 30) this.jugadores.push(this.fila());
  }

  quitarJugador(i: number): void {
    this.jugadores.removeAt(i);
  }

  enviar(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const v = this.form.getRawValue();
    const jugadores = v.jugadores
      .filter((j) => j.nombre.trim() !== '')
      .map((j) => ({
        nombre: j.nombre.trim(),
        numeroCamiseta: j.numeroCamiseta === null || String(j.numeroCamiseta) === '' ? null : Number(j.numeroCamiseta)
      }));

    this.enviando.set(true);
    this.servicio.inscribir({
      idCampeonato: this.campeonato().id,
      nombreEquipo: v.nombreEquipo.trim(),
      telefono: v.telefono.trim(),
      jugadores
    }).subscribe({
      next: (s) => {
        this.enviando.set(false);
        this.mostrarForm.set(false);
        this.misSolicitudes.update((lista) => [s, ...lista]);
        if (s.estado === 'APROBADA') {
          this.toast.exito(`¡${s.nombreEquipo} quedó inscrito!`, `Ya aparece en la lista de equipos de ${s.campeonatoNombre}.`);
          this.equipoInscrito.emit();
        } else {
          this.toast.info('Solicitud enviada', 'El administrador revisará tu inscripción. Verás la respuesta aquí y en "Mis reservas".');
        }
      },
      error: (err: HttpErrorResponse) => {
        this.enviando.set(false);
        this.toast.error('No se pudo inscribir el equipo', mensajeDeError(err, 'Revisa los datos e intenta de nuevo.'));
      }
    });
  }

  retirar(s: SolicitudInscripcion): void {
    this.servicio.retirar(s.id).subscribe({
      next: (actualizada) => {
        this.misSolicitudes.update((lista) => lista.map((x) => (x.id === actualizada.id ? actualizada : x)));
        this.toast.info('Solicitud retirada', actualizada.nombreEquipo);
      },
      error: (err: HttpErrorResponse) => this.toast.error('No se pudo retirar', mensajeDeError(err, 'Intenta nuevamente.'))
    });
  }

  invalido(campo: 'nombreEquipo' | 'telefono'): boolean {
    const c = this.form.controls[campo];
    return c.invalid && c.touched;
  }

  private fila() {
    return this.fb.nonNullable.group({
      nombre: ['', [Validators.maxLength(100)]],
      numeroCamiseta: [null as number | null, [Validators.min(0), Validators.max(99)]]
    });
  }
}