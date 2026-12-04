import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormArray, FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { forkJoin } from 'rxjs';
import { CampeonatoService } from '../../services/campeonato.service';
import {
  CANTIDADES_VALIDAS,
  Campeonato,
  Equipo,
  EquipoRequest,
  Fase,
  MAX_EQUIPOS,
  Partido,
  PosicionesGrupo
} from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';
import { TablaPosiciones } from '../torneo/tabla-posiciones/tabla-posiciones';
import { ListaPartidos } from '../torneo/lista-partidos/lista-partidos';
import { Llaves } from '../torneo/llaves/llaves';
import { ResultadoForm } from '../torneo/resultado-form/resultado-form';
import { SolicitudesInscripcion } from '../solicitudes-inscripcion/solicitudes-inscripcion';
import { ProgramarPartido } from '../torneo/programar-partido/programar-partido';
import { CanchaService } from '../../services/cancha.service';
import { Cancha } from '../../models/cancha';
import { textoProgramacion } from '../../models/campeonato';

const SIGUIENTE: Record<Fase, Fase | null> = { GRUPOS: null, CUARTOS: 'SEMIFINAL', SEMIFINAL: 'FINAL', FINAL: null };

/**
 * Gestión de un torneo (/admin/campeonatos/:id/gestion):
 * inscripción de equipos → generar fixture → resultados de grupos → generar llaves → eliminatoria → campeón.
 */
@Component({
  selector: 'app-admin-torneo',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink, TablaPosiciones, ListaPartidos, Llaves, ResultadoForm, SolicitudesInscripcion,
    ProgramarPartido],
  templateUrl: './admin-torneo.html',
  styleUrl: './admin-torneo.css'
})
export class AdminTorneo implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly route = inject(ActivatedRoute);
  private readonly toast = inject(ToastService);
  private readonly canchaService = inject(CanchaService);

  readonly cantidadesValidas = CANTIDADES_VALIDAS;
  readonly maxEquipos = MAX_EQUIPOS;
  private idCampeonato = 0;

  readonly campeonato = signal<Campeonato | null>(null);
  readonly equipos = signal<Equipo[]>([]);
  readonly partidos = signal<Partido[]>([]);
  readonly posiciones = signal<PosicionesGrupo[]>([]);
  readonly loading = signal(true);
  readonly procesando = signal(false);
  readonly errorMessage = signal('');
  readonly confirmandoFixture = signal(false);
  readonly retirandoId = signal<number | null>(null);
  readonly partidoEditando = signal<Partido | null>(null);
  /** Mejora 4: partido al que se le está asignando cancha y horario. */
  readonly partidoProgramando = signal<Partido | null>(null);
  readonly canchas = signal<Cancha[]>([]);

  readonly equipoForm = this.fb.nonNullable.group({
    nombre: ['', [Validators.required, Validators.maxLength(100)]],
    delegado: ['', [Validators.maxLength(100)]],
    telefono: ['', [Validators.maxLength(20), Validators.pattern(/^[0-9+ ]*$/)]],
    jugadores: this.fb.array([this.filaJugador(), this.filaJugador()])
  });

  readonly enInscripciones = computed(() => this.campeonato()?.estado === 'INSCRIPCIONES');
  readonly enCurso = computed(() => this.campeonato()?.estado === 'EN_CURSO');
  readonly cantidadValida = computed(() => CANTIDADES_VALIDAS.includes(this.equipos().length));
  readonly deGrupos = computed(() => this.partidos().filter((p) => p.fase === 'GRUPOS'));
  readonly hayEliminatoria = computed(() => this.partidos().some((p) => p.fase !== 'GRUPOS'));
  readonly pendientesGrupos = computed(() => this.deGrupos().filter((p) => p.estado === 'PENDIENTE').length);
  readonly puedeGenerarLlaves = computed(() =>
    this.enCurso() && this.deGrupos().length > 0 && this.pendientesGrupos() === 0 && !this.hayEliminatoria());

  /** Partidos que se pueden registrar o corregir ahora (mismas reglas que el backend). */
  readonly editables = computed<ReadonlySet<number>>(() => {
    if (!this.enCurso()) return new Set();
    const partidos = this.partidos();
    const ids = partidos
      .filter((p) => {
        if (p.fase === 'GRUPOS') return !this.hayEliminatoria();
        const siguiente = SIGUIENTE[p.fase];
        return !siguiente || !partidos.some((x) => x.fase === siguiente);
      })
      .map((p) => p.id);
    return new Set(ids);
  });

  /** Partidos pendientes a los que se puede asignar cancha y horario (no en campeonatos cerrados). */
  readonly programables = computed<ReadonlySet<number>>(() => {
    const estado = this.campeonato()?.estado;
    if (estado === 'FINALIZADO' || estado === 'CANCELADO') return new Set();
    return new Set(this.partidos().filter((p) => p.estado === 'PENDIENTE').map((p) => p.id));
  });

  get jugadores(): FormArray {
    return this.equipoForm.controls.jugadores;
  }

  ngOnInit(): void {
    this.idCampeonato = Number(this.route.snapshot.paramMap.get('id'));
    this.cargar();
  }

  cargar(): void {
    const id = this.idCampeonato;
    forkJoin({
      campeonato: this.campeonatoService.obtener(id),
      equipos: this.campeonatoService.equipos(id),
      partidos: this.campeonatoService.partidos(id),
      posiciones: this.campeonatoService.posiciones(id)
    }).subscribe({
      next: (d) => {
        const campeonAnterior = this.campeonato()?.campeon ?? null;
        if (!campeonAnterior && d.campeonato.campeon && this.campeonato() !== null) {
          this.toast.exito(`🏆 ¡${d.campeonato.campeon} es el campeón!`, `${d.campeonato.nombre} quedó FINALIZADO.`);
        }
        this.campeonato.set(d.campeonato);
        this.equipos.set(d.equipos);
        this.partidos.set(d.partidos);
        this.posiciones.set(d.posiciones);
        this.loading.set(false);
        this.procesando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar el campeonato.'));
        this.loading.set(false);
        this.procesando.set(false);
      }
    });
  }

  // ---------- Equipos ----------

  private filaJugador() {
    return this.fb.nonNullable.group({
      nombre: ['', [Validators.maxLength(100)]],
      numeroCamiseta: [null as number | null, [Validators.min(0), Validators.max(99)]]
    });
  }

  agregarFila(): void {
    this.jugadores.push(this.filaJugador());
  }

  quitarFila(i: number): void {
    this.jugadores.removeAt(i);
  }

  inscribir(): void {
    this.errorMessage.set('');
    if (this.equipoForm.invalid) {
      this.equipoForm.markAllAsTouched();
      this.errorMessage.set('Revisa los datos del equipo: el nombre es obligatorio y las camisetas van de 0 a 99.');
      return;
    }
    const v = this.equipoForm.getRawValue();
    const solicitud: EquipoRequest = {
      nombre: v.nombre.trim(),
      delegado: v.delegado.trim() || null,
      telefono: v.telefono.trim() || null,
      // Las filas sin nombre se ignoran
      jugadores: v.jugadores
        .filter((j) => j.nombre.trim() !== '')
        .map((j) => ({
          nombre: j.nombre.trim(),
          numeroCamiseta: j.numeroCamiseta === null || String(j.numeroCamiseta) === '' ? null : Number(j.numeroCamiseta)
        }))
    };
    this.procesando.set(true);
    this.campeonatoService.inscribirEquipo(this.idCampeonato, solicitud).subscribe({
      next: (e) => {
        this.equipos.update((lista) => [...lista, e].sort((a, b) => a.nombre.localeCompare(b.nombre)));
        this.toast.exito(`Equipo inscrito: ${e.nombre}`, `${e.jugadores.length} jugador(es) · ${this.equipos().length} equipos en total.`);
        this.equipoForm.reset();
        this.jugadores.clear();
        this.jugadores.push(this.filaJugador());
        this.jugadores.push(this.filaJugador());
        this.procesando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo inscribir el equipo', mensajeDeError(err, 'Intenta nuevamente.'));
        this.procesando.set(false);
      }
    });
  }

  retirar(e: Equipo): void {
    this.campeonatoService.eliminarEquipo(e.id).subscribe({
      next: () => {
        this.equipos.update((lista) => lista.filter((x) => x.id !== e.id));
        this.toast.exito('Equipo retirado', e.nombre);
        this.retirandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo retirar el equipo', mensajeDeError(err, 'Intenta nuevamente.'));
        this.retirandoId.set(null);
      }
    });
  }

  // ---------- Fixture y llaves ----------

  generarFixture(): void {
    this.confirmandoFixture.set(false);
    this.procesando.set(true);
    this.campeonatoService.generarFixture(this.idCampeonato).subscribe({
      next: (partidos) => {
        this.toast.exito('Fixture generado', `${partidos.length} partidos de grupos. Las inscripciones quedaron cerradas.`);
        this.cargar();
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo generar el fixture', mensajeDeError(err, 'Intenta nuevamente.'));
        this.procesando.set(false);
      }
    });
  }

  generarLlaves(): void {
    this.procesando.set(true);
    this.campeonatoService.generarLlaves(this.idCampeonato).subscribe({
      next: (llaves) => {
        this.toast.exito('Llaves generadas', `${llaves.length} partidos de ${llaves[0]?.fase === 'CUARTOS' ? 'cuartos de final' : 'semifinal'}.`);
        this.cargar();
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudieron generar las llaves', mensajeDeError(err, 'Intenta nuevamente.'));
        this.procesando.set(false);
      }
    });
  }

  // ---------- Resultados ----------

  editarPartido(p: Partido): void {
    this.partidoEditando.set(p);
  }

  equipo(id: number): Equipo | undefined {
    return this.equipos().find((e) => e.id === id);
  }

  /** Abre el formulario de cancha y horario; la primera vez trae las canchas. */
  abrirProgramar(p: Partido): void {
    this.partidoEditando.set(null);
    if (this.canchas().length > 0) {
      this.partidoProgramando.set(p);
      return;
    }
    this.canchaService.getCanchas().subscribe({
      next: (lista) => {
        this.canchas.set(lista);
        this.partidoProgramando.set(p);
      },
      error: (err: HttpErrorResponse) =>
        this.toast.error('No se pudieron cargar las canchas', mensajeDeError(err, 'Intenta nuevamente.'))
    });
  }

  partidoProgramado(p: Partido): void {
    this.partidoProgramando.set(null);
    this.partidos.update((lista) => lista.map((x) => (x.id === p.id ? p : x)));
    const donde = textoProgramacion(p);
    this.toast.exito(donde ? 'Partido programado' : 'Horario liberado',
      donde ? `${p.local} vs ${p.visitante} · ${donde}` : `${p.local} vs ${p.visitante} ya no ocupa la cancha`);
  }

  resultadoGuardado(p: Partido): void {
    this.partidoEditando.set(null);
    const marcador = `${p.local} ${p.golesLocal} - ${p.golesVisitante} ${p.visitante}`;
    this.toast.exito('Resultado guardado', marcador);
    this.cargar();
  }
}