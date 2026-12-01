# Fase 7b frontend (inscripcion en linea de equipos). Aplicar DESPUES de fase7-frontend.ps1: escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase7b-frontend.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\package.json")) { Write-Host "No encuentro $base\package.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\app\models\campeonato.ts' @'
/** Estados válidos (EstadoCampeonato.java). */
export type EstadoCampeonato = 'INSCRIPCIONES' | 'EN_CURSO' | 'FINALIZADO' | 'CANCELADO';

export const ESTADOS_CAMPEONATO: readonly EstadoCampeonato[] = ['INSCRIPCIONES', 'EN_CURSO', 'FINALIZADO', 'CANCELADO'];

/** Inscripción en línea (ModoInscripcion.java): la elige el administrador en cada campeonato. */
export type ModoInscripcion = 'APROBACION' | 'DIRECTA';

export const MODOS_INSCRIPCION: { valor: ModoInscripcion; nombre: string; ayuda: string }[] = [
  { valor: 'APROBACION', nombre: 'Con aprobación del administrador',
    ayuda: 'El cliente envía la solicitud y tú la apruebas o rechazas en "Gestionar torneo".' },
  { valor: 'DIRECTA', nombre: 'Directa',
    ayuda: 'El equipo queda inscrito al instante si hay cupo y el nombre no se repite.' }
];

/** Fases del torneo, en orden (Fase.java). */
export type Fase = 'GRUPOS' | 'CUARTOS' | 'SEMIFINAL' | 'FINAL';

export const FASES_ELIMINATORIAS: readonly Fase[] = ['CUARTOS', 'SEMIFINAL', 'FINAL'];

export const NOMBRE_FASE: Record<Fase, string> = {
  GRUPOS: 'Fase de grupos',
  CUARTOS: 'Cuartos de final',
  SEMIFINAL: 'Semifinal',
  FINAL: 'Final'
};

/** Cantidades de equipos con las que se puede generar el fixture. */
export const CANTIDADES_VALIDAS: readonly number[] = [8, 10, 12, 14, 16];
export const MAX_EQUIPOS = 16;

/** CampeonatoResponse.java */
export interface Campeonato {
  id: number;
  nombre: string;
  fechaInicio: string;
  fechaFin: string | null;
  premio: number | null;
  estado: EstadoCampeonato;
  campeon: string | null;
  /** Agregado con la inscripción en línea. */
  modoInscripcion?: ModoInscripcion;
}

/** CampeonatoRequest.java */
export interface CampeonatoRequest {
  nombre: string;
  fechaInicio: string;
  fechaFin: string | null;
  premio: number | null;
  estado?: EstadoCampeonato;
  modoInscripcion?: ModoInscripcion;
}

/** JugadorResponse.java */
export interface Jugador {
  id: number;
  nombre: string;
  numeroCamiseta: number | null;
}

/** JugadorRequest.java */
export interface JugadorRequest {
  nombre: string;
  numeroCamiseta: number | null;
}

/** EquipoResponse.java (telefono llega null si no hay sesión). */
export interface Equipo {
  id: number;
  idCampeonato: number;
  nombre: string;
  delegado: string | null;
  telefono: string | null;
  grupo: string | null;
  jugadores: Jugador[];
}

/** EquipoRequest.java */
export interface EquipoRequest {
  nombre: string;
  delegado: string | null;
  telefono: string | null;
  jugadores: JugadorRequest[];
}

/** GolResponse.java */
export interface Gol {
  idJugador: number;
  jugador: string;
  idEquipo: number;
  cantidad: number;
}

/** PartidoResponse.java */
export interface Partido {
  id: number;
  idCampeonato: number;
  fase: Fase;
  grupo: string | null;
  jornada: number | null;
  llave: number | null;
  idLocal: number;
  local: string;
  idVisitante: number;
  visitante: string;
  golesLocal: number | null;
  golesVisitante: number | null;
  penalesLocal: number | null;
  penalesVisitante: number | null;
  estado: 'PENDIENTE' | 'JUGADO';
  idGanador: number | null;
  ganador: string | null;
  goles: Gol[];
}

/** GolRequest.java */
export interface GolRequest {
  idJugador: number;
  cantidad: number;
}

/** ResultadoRequest.java */
export interface ResultadoRequest {
  golesLocal: number;
  golesVisitante: number;
  penalesLocal: number | null;
  penalesVisitante: number | null;
  goles: GolRequest[];
}

/** Fila de PosicionesResponse.java */
export interface FilaPosicion {
  posicion: number;
  idEquipo: number;
  equipo: string;
  pj: number;
  pg: number;
  pe: number;
  pp: number;
  gf: number;
  gc: number;
  dg: number;
  pts: number;
  clasificado: boolean;
}

/** PosicionesResponse.java */
export interface PosicionesGrupo {
  grupo: string;
  filas: FilaPosicion[];
}

/** GoleadorResponse.java */
export interface Goleador {
  posicion: number;
  idJugador: number;
  jugador: string;
  equipo: string;
  goles: number;
}
'@

Escribir 'src\app\models\inscripcion.ts' @'
import { JugadorRequest } from './campeonato';

export type EstadoSolicitud = 'PENDIENTE' | 'APROBADA' | 'RECHAZADA' | 'RETIRADA';

/** Cuerpo de POST /api/mis-inscripciones (InscripcionRequest.java). El delegado es la persona de la cuenta. */
export interface InscripcionRequest {
  idCampeonato: number;
  nombreEquipo: string;
  telefono: string;
  jugadores: JugadorRequest[];
}

/** SolicitudInscripcionResponse.java */
export interface SolicitudInscripcion {
  id: number;
  idCampeonato: number;
  campeonatoNombre: string;
  nombreEquipo: string;
  delegado: string | null;
  telefono: string | null;
  correo: string;
  jugadores: JugadorRequest[];
  estado: EstadoSolicitud;
  motivoRechazo: string | null;
  idEquipo: number | null;
  fechaSolicitud: string;
  fechaRespuesta: string | null;
}

export const NOMBRE_ESTADO_SOLICITUD: Record<EstadoSolicitud, string> = {
  PENDIENTE: 'Pendiente de aprobación',
  APROBADA: 'Inscrito',
  RECHAZADA: 'Rechazada',
  RETIRADA: 'Retirada'
};
'@

Escribir 'src\app\services\inscripcion.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { EstadoSolicitud, InscripcionRequest, SolicitudInscripcion } from '../models/inscripcion';

/** Inscripción en línea de equipos: lado del cliente (/mis-inscripciones) y del administrador (/solicitudes-inscripcion). */
@Injectable({
  providedIn: 'root'
})
export class InscripcionService {
  private readonly http = inject(HttpClient);

  // ---------- Cliente con Google ----------

  /** POST /api/mis-inscripciones → APROBADA (modo directo) o PENDIENTE (con aprobación). */
  inscribir(solicitud: InscripcionRequest): Observable<SolicitudInscripcion> {
    return this.http.post<SolicitudInscripcion>(`${API_URL}/mis-inscripciones`, solicitud);
  }

  misInscripciones(): Observable<SolicitudInscripcion[]> {
    return this.http.get<SolicitudInscripcion[]>(`${API_URL}/mis-inscripciones`);
  }

  retirar(id: number): Observable<SolicitudInscripcion> {
    return this.http.patch<SolicitudInscripcion>(`${API_URL}/mis-inscripciones/${id}/retirar`, {});
  }

  // ---------- Administrador ----------

  solicitudes(idCampeonato: number, estado?: EstadoSolicitud): Observable<SolicitudInscripcion[]> {
    let params = new HttpParams().set('idCampeonato', idCampeonato);
    if (estado) params = params.set('estado', estado);
    return this.http.get<SolicitudInscripcion[]>(`${API_URL}/solicitudes-inscripcion`, { params });
  }

  aprobar(id: number): Observable<SolicitudInscripcion> {
    return this.http.patch<SolicitudInscripcion>(`${API_URL}/solicitudes-inscripcion/${id}/aprobar`, {});
  }

  rechazar(id: number, motivo: string | null): Observable<SolicitudInscripcion> {
    return this.http.patch<SolicitudInscripcion>(`${API_URL}/solicitudes-inscripcion/${id}/rechazar`, { motivo });
  }
}
'@

Escribir 'src\app\services\inscripcion.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { InscripcionService } from './inscripcion.service';

describe('InscripcionService', () => {
  let service: InscripcionService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(InscripcionService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('solicitudes filtra por campeonato y estado', () => {
    service.solicitudes(3, 'PENDIENTE').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${API}/solicitudes-inscripcion`);
    expect(req.request.params.get('idCampeonato')).toBe('3');
    expect(req.request.params.get('estado')).toBe('PENDIENTE');
    req.flush([]);
  });

  it('rechazar envía el motivo', () => {
    service.rechazar(8, 'Faltan jugadores').subscribe();
    const req = httpMock.expectOne(`${API}/solicitudes-inscripcion/8/rechazar`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ motivo: 'Faltan jugadores' });
    req.flush({});
  });
});
'@

Escribir 'src\app\components\campeonato-form\campeonato-form.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { AbstractControl, FormBuilder, ReactiveFormsModule, ValidationErrors, Validators } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { CampeonatoService } from '../../services/campeonato.service';
import { CampeonatoRequest, ESTADOS_CAMPEONATO, EstadoCampeonato, MODOS_INSCRIPCION, ModoInscripcion } from '../../models/campeonato';
import { ApiError, mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

type Campo = 'nombre' | 'fechaInicio' | 'fechaFin' | 'premio';

/** La fecha de fin no puede ser anterior a la de inicio (igual que el backend). */
function fechasValidas(grupo: AbstractControl): ValidationErrors | null {
  const inicio = grupo.get('fechaInicio')?.value as string;
  const fin = grupo.get('fechaFin')?.value as string;
  return inicio && fin && fin < inicio ? { fechas: true } : null;
}

/**
 * Crear (/admin/campeonatos/nuevo) o editar (/admin/campeonatos/:id/editar) un campeonato.
 * Al crear, nace en INSCRIPCIONES; el estado solo se puede cambiar al editar.
 */
@Component({
  selector: 'app-campeonato-form',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './campeonato-form.html',
  styleUrl: './campeonato-form.css'
})
export class CampeonatoForm implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly toast = inject(ToastService);

  readonly estados = ESTADOS_CAMPEONATO;
  readonly modos = MODOS_INSCRIPCION;

  readonly form = this.fb.nonNullable.group({
    nombre: ['', [Validators.required, Validators.maxLength(150)]],
    fechaInicio: ['', [Validators.required]],
    fechaFin: [''],
    premio: [null as number | null, [Validators.min(0)]],
    estado: ['INSCRIPCIONES' as EstadoCampeonato],
    modoInscripcion: ['APROBACION' as ModoInscripcion]
  }, { validators: fechasValidas });

  readonly idEditando = signal<number | null>(null);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');
  readonly erroresServidor = signal<Partial<Record<Campo, string>>>({});

  ngOnInit(): void {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (!idParam) {
      return;
    }
    const id = Number(idParam);
    this.idEditando.set(id);
    this.cargando.set(true);
    this.campeonatoService.obtener(id).subscribe({
      next: (c) => {
        this.form.setValue({
          nombre: c.nombre,
          fechaInicio: c.fechaInicio,
          fechaFin: c.fechaFin ?? '',
          premio: c.premio,
          estado: c.estado,
          modoInscripcion: c.modoInscripcion ?? 'APROBACION'
        });
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar el campeonato.'));
        this.cargando.set(false);
      }
    });
  }

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const v = this.form.getRawValue();
    const id = this.idEditando();
    const solicitud: CampeonatoRequest = {
      nombre: v.nombre.trim(),
      fechaInicio: v.fechaInicio,
      fechaFin: v.fechaFin || null,
      premio: v.premio === null || String(v.premio) === '' ? null : Number(v.premio),
      modoInscripcion: v.modoInscripcion,
      ...(id !== null ? { estado: v.estado } : {})
    };

    this.guardando.set(true);
    this.errorMessage.set('');
    this.erroresServidor.set({});
    const peticion = id === null
      ? this.campeonatoService.crear(solicitud)
      : this.campeonatoService.actualizar(id, solicitud);

    peticion.subscribe({
      next: (c) => {
        this.toast.exito(id === null ? 'Campeonato creado' : 'Cambios guardados',
          id === null ? `${c.nombre}: ya puedes inscribir equipos.` : c.nombre);
        this.router.navigate(['/admin/campeonatos', c.id, 'gestion']);
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        const cuerpo = err.error as Partial<ApiError> | null;
        if (err.status === 400 && cuerpo?.errores) {
          this.erroresServidor.set(cuerpo.errores as Partial<Record<Campo, string>>);
        }
        this.errorMessage.set(mensajeDeError(err, 'No fue posible guardar el campeonato.'));
      }
    });
  }

  invalido(campo: Campo): boolean {
    const c = this.form.controls[campo];
    return (c.invalid && c.touched) || !!this.erroresServidor()[campo];
  }

  mensaje(campo: Campo): string {
    const e = this.form.controls[campo].errors;
    if (e?.['required']) return 'Este campo es obligatorio.';
    if (e?.['maxlength']) return `Máximo ${e['maxlength'].requiredLength} caracteres.`;
    if (e?.['min']) return 'No puede ser negativo.';
    return this.erroresServidor()[campo] ?? '';
  }
}
'@

Escribir 'src\app\components\campeonato-form\campeonato-form.html' @'
<section class="form-page">
  <a class="back" routerLink="/admin/campeonatos">← Volver a campeonatos</a>
  <h1>{{ idEditando() === null ? 'Nuevo campeonato' : 'Editar campeonato' }}</h1>

  @if (cargando()) {
    <p class="message">Cargando...</p>
  } @else {
    <form [formGroup]="form" (ngSubmit)="onSubmit()" novalidate>
      <label for="nombre">Nombre</label>
      <input id="nombre" type="text" formControlName="nombre" maxlength="150"
             placeholder="Copa Verano 2027" [class.input-error]="invalido('nombre')" />
      @if (invalido('nombre')) { <small class="field-error">{{ mensaje('nombre') }}</small> }

      <div class="fila">
        <div class="campo">
          <label for="fechaInicio">Fecha de inicio</label>
          <input id="fechaInicio" type="date" formControlName="fechaInicio" [class.input-error]="invalido('fechaInicio')" />
          @if (invalido('fechaInicio')) { <small class="field-error">{{ mensaje('fechaInicio') }}</small> }
        </div>
        <div class="campo">
          <label for="fechaFin">Fecha de fin (opcional)</label>
          <input id="fechaFin" type="date" formControlName="fechaFin" [class.input-error]="form.hasError('fechas')" />
        </div>
      </div>
      @if (form.hasError('fechas')) {
        <small class="field-error">La fecha de fin no puede ser anterior a la de inicio.</small>
      }

      <label for="premio">Premio en S/ (opcional)</label>
      <input id="premio" type="number" formControlName="premio" min="0" step="50" [class.input-error]="invalido('premio')" />
      @if (invalido('premio')) { <small class="field-error">{{ mensaje('premio') }}</small> }

      <label for="modoInscripcion">Inscripción en línea de equipos</label>
      <select id="modoInscripcion" formControlName="modoInscripcion">
        @for (m of modos; track m.valor) { <option [value]="m.valor">{{ m.nombre }}</option> }
      </select>
      @for (m of modos; track m.valor) {
        @if (form.controls.modoInscripcion.value === m.valor) { <small class="ayuda">{{ m.ayuda }}</small> }
      }

      @if (idEditando() !== null) {
        <label for="estado">Estado</label>
        <select id="estado" formControlName="estado">
          @for (e of estados; track e) { <option [value]="e">{{ e }}</option> }
        </select>
        <small class="ayuda">El estado cambia solo al generar el fixture y al jugar la final. Úsalo para cancelar un torneo.</small>
      } @else {
        <p class="ayuda">El campeonato empezará en <b>INSCRIPCIONES</b> para que inscribas equipos.</p>
      }

      @if (errorMessage()) { <p class="error">{{ errorMessage() }}</p> }

      <div class="botones">
        <button type="submit" [disabled]="guardando()">
          {{ guardando() ? 'Guardando...' : (idEditando() === null ? 'Crear campeonato' : 'Guardar cambios') }}
        </button>
        <a class="cancelar" routerLink="/admin/campeonatos">Cancelar</a>
      </div>
    </form>
  }
</section>
'@

Escribir 'src\app\components\inscripcion-campeonato\inscripcion-campeonato.ts' @'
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
'@

Escribir 'src\app\components\inscripcion-campeonato\inscripcion-campeonato.html' @'
<section class="inscripcion">
  <div class="titulo">
    <span class="icono">📝</span>
    <div>
      <h2>Inscripciones abiertas</h2>
      <p>
        {{ equiposInscritos() }}/{{ maxEquipos }} equipos ·
        {{ directa() ? 'Inscripción directa: tu equipo entra al instante.' : 'Tu solicitud la aprueba el administrador del recinto.' }}
      </p>
    </div>
  </div>

  @if (!auth.autenticado()) {
    <p class="aviso">
      ¿Quieres participar?
      <a routerLink="/login" [queryParams]="{ returnUrl: '/campeonatos/' + campeonato().id }">Inicia sesión con tu cuenta de Google</a>
      para inscribir a tu equipo.
    </p>
  } @else if (!conGoogle()) {
    <p class="aviso">Como administrador, inscribe equipos desde <a [routerLink]="['/admin/campeonatos', campeonato().id, 'gestion']">Gestionar torneo</a>.</p>
  } @else {
    @if (miSolicitud(); as s) {
      <div class="estado" [class]="'estado-' + s.estado.toLowerCase()">
        <strong>{{ s.nombreEquipo }}</strong> · {{ nombreEstado[s.estado] }}
        @if (s.estado === 'PENDIENTE') {
          <button type="button" class="link" (click)="retirar(s)">Retirar solicitud</button>
        }
        @if (s.estado === 'RECHAZADA' && s.motivoRechazo) {
          <small>Motivo: {{ s.motivoRechazo }}</small>
        }
      </div>
    }

    @if (!activa()) {
      @if (sinCupo()) {
        <p class="aviso">Ya no hay cupos: el campeonato tiene {{ maxEquipos }} equipos.</p>
      } @else if (!mostrarForm()) {
        <button type="button" class="principal" (click)="mostrarForm.set(true)">Inscribir mi equipo</button>
      } @else {
        <form [formGroup]="form" (ngSubmit)="enviar()" novalidate>
          <div class="fila">
            <div>
              <label for="nombreEquipo">Nombre del equipo</label>
              <input id="nombreEquipo" type="text" maxlength="100" formControlName="nombreEquipo"
                     [class.input-error]="invalido('nombreEquipo')" />
              @if (invalido('nombreEquipo')) { <small class="field-error">El nombre del equipo es obligatorio.</small> }
            </div>
            <div>
              <label for="telefono">Teléfono del delegado</label>
              <input id="telefono" type="tel" maxlength="20" formControlName="telefono" placeholder="987654321"
                     [class.input-error]="invalido('telefono')" />
              @if (invalido('telefono')) { <small class="field-error">Ingresa un teléfono (solo números).</small> }
            </div>
          </div>
          <p class="delegado">Delegado: <strong>{{ auth.usuario()?.nombre }}</strong> ({{ auth.usuario()?.email }})</p>

          <label>Jugadores <small>(puedes completarlos luego en el recinto)</small></label>
          <div formArrayName="jugadores" class="jugadores">
            @for (j of jugadores.controls; track $index; let i = $index) {
              <div class="jugador" [formGroupName]="i">
                <input type="number" min="0" max="99" formControlName="numeroCamiseta" placeholder="N°" class="numero" />
                <input type="text" maxlength="100" formControlName="nombre" [placeholder]="'Jugador ' + (i + 1)" />
                <button type="button" class="quitar" aria-label="Quitar jugador" (click)="quitarJugador(i)">✕</button>
              </div>
            }
          </div>
          <button type="button" class="link" (click)="agregarJugador()">+ Agregar jugador</button>

          <div class="botones">
            <button type="submit" class="principal" [disabled]="enviando()">
              {{ enviando() ? 'Enviando...' : (directa() ? 'Inscribir equipo' : 'Enviar solicitud') }}
            </button>
            <button type="button" class="secundario" (click)="mostrarForm.set(false)">Cancelar</button>
          </div>
        </form>
      }
    }
  }
</section>
'@

Escribir 'src\app\components\inscripcion-campeonato\inscripcion-campeonato.css' @'
.inscripcion {
  margin: 16px 0;
  padding: 16px 18px;
  background: #f0fdf4;
  border: 1px solid #86efac;
  border-radius: 12px;
  color: #1f2937;
}

.titulo {
  display: flex;
  gap: 12px;
  align-items: center;
}

.titulo h2 {
  margin: 0;
  font-size: 18px;
}

.titulo p {
  margin: 2px 0 0;
  color: #166534;
  font-size: 14px;
}

.icono {
  font-size: 26px;
}

.aviso {
  margin: 12px 0 0;
}

.aviso a {
  color: #15803d;
  font-weight: 700;
}

.estado {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
  margin-top: 12px;
  padding: 10px 12px;
  border-radius: 8px;
  background: white;
  border: 1px solid #e2e8f0;
}

.estado small {
  width: 100%;
  color: #b91c1c;
}

.estado-aprobada {
  border-color: #22c55e;
  color: #166534;
}

.estado-pendiente {
  border-color: #f59e0b;
  color: #92400e;
}

.estado-rechazada,
.estado-retirada {
  color: #64748b;
}

form {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin-top: 12px;
}

.fila {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 12px;
}

label {
  display: block;
  font-weight: 600;
  margin: 6px 0 4px;
}

label small {
  font-weight: 400;
  color: #64748b;
}

input {
  width: 100%;
  box-sizing: border-box;
  padding: 8px 10px;
  border: 1px solid #cbd5e1;
  border-radius: 8px;
  font: inherit;
}

.input-error {
  border-color: #dc2626;
}

.field-error {
  color: #b91c1c;
}

.delegado {
  margin: 4px 0;
  font-size: 14px;
  color: #475569;
}

.jugadores {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 6px 12px;
}

.jugador {
  display: flex;
  gap: 6px;
}

.numero {
  width: 64px;
  flex-shrink: 0;
}

.quitar {
  padding: 0 8px;
  color: #94a3b8;
  background: transparent;
  border: none;
  cursor: pointer;
}

.botones {
  display: flex;
  gap: 10px;
  margin-top: 8px;
}

button {
  font-weight: 600;
  cursor: pointer;
}

.principal {
  margin-top: 12px;
  padding: 10px 16px;
  color: white;
  background: #16a34a;
  border: none;
  border-radius: 8px;
}

.principal:disabled {
  background: #86efac;
}

.secundario {
  margin-top: 12px;
  padding: 10px 16px;
  color: #1e3a8a;
  background: #e0e7ff;
  border: none;
  border-radius: 8px;
}

.link {
  align-self: flex-start;
  padding: 0;
  color: #15803d;
  background: none;
  border: none;
  text-decoration: underline;
}
'@

Escribir 'src\app\components\inscripcion-campeonato\inscripcion-campeonato.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { InscripcionCampeonato } from './inscripcion-campeonato';
import { AuthService } from '../../services/auth.service';
import { Campeonato } from '../../models/campeonato';

describe('InscripcionCampeonato', () => {
  let fixture: ComponentFixture<InscripcionCampeonato>;
  let component: InscripcionCampeonato;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  const campeonato = (modo: 'APROBACION' | 'DIRECTA'): Campeonato => ({
    id: 3, nombre: 'Copa Verano', fechaInicio: '2099-01-10', fechaFin: null, premio: null,
    estado: 'INSCRIPCIONES', campeon: null, modoInscripcion: modo
  });

  async function iniciar(conGoogle: boolean, modo: 'APROBACION' | 'DIRECTA' = 'APROBACION') {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [InscripcionCampeonato],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);
    if (conGoogle) {
      TestBed.inject(AuthService).loginConGoogle('id-token').subscribe();
      httpMock.expectOne(`${API}/auth/google`).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600,
        rol: 'CLIENTE', nombre: 'Ana', email: 'ana@gmail.com', foto: null });
    }
    fixture = TestBed.createComponent(InscripcionCampeonato);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('campeonato', campeonato(modo));
    fixture.componentRef.setInput('equiposInscritos', 4);
    fixture.detectChanges();
    if (conGoogle) {
      httpMock.expectOne(`${API}/mis-inscripciones`).flush([]);
    }
    await fixture.whenStable();
  }

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('sin sesión invita a entrar con Google', async () => {
    await iniciar(false);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Inicia sesión con tu cuenta de Google');
  });

  it('envía equipo, teléfono y solo los jugadores con nombre', async () => {
    await iniciar(true, 'DIRECTA');
    const inscrito = vi.fn();
    component.equipoInscrito.subscribe(inscrito);
    component.form.patchValue({ nombreEquipo: ' Los Halcones ', telefono: '987654321' });
    component.jugadores.at(0).setValue({ nombre: 'Juan', numeroCamiseta: 10 });

    component.enviar();
    const req = httpMock.expectOne(`${API}/mis-inscripciones`);
    expect(req.request.body).toEqual({
      idCampeonato: 3, nombreEquipo: 'Los Halcones', telefono: '987654321',
      jugadores: [{ nombre: 'Juan', numeroCamiseta: 10 }]
    });
    req.flush({ id: 1, idCampeonato: 3, campeonatoNombre: 'Copa Verano', nombreEquipo: 'Los Halcones', delegado: 'Ana',
      telefono: '987654321', correo: 'ana@gmail.com', jugadores: [], estado: 'APROBADA', motivoRechazo: null, idEquipo: 9,
      fechaSolicitud: '2026-12-01T10:00:00', fechaRespuesta: null });

    expect(inscrito).toHaveBeenCalled();
    expect(component.activa()).toBe(true);
  });

  it('una solicitud pendiente se muestra y no deja enviar otra', async () => {
    await iniciar(true);
    component.misSolicitudes.set([{ id: 2, idCampeonato: 3, campeonatoNombre: 'Copa Verano', nombreEquipo: 'Los Halcones',
      delegado: 'Ana', telefono: null, correo: 'ana@gmail.com', jugadores: [], estado: 'PENDIENTE', motivoRechazo: null,
      idEquipo: null, fechaSolicitud: '2026-12-01T10:00:00', fechaRespuesta: null }]);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    expect(html.textContent).toContain('Pendiente de aprobación');
    expect(html.querySelector('button.principal')).toBeNull();
  });
});
'@

Escribir 'src\app\components\solicitudes-inscripcion\solicitudes-inscripcion.ts' @'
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
'@

Escribir 'src\app\components\solicitudes-inscripcion\solicitudes-inscripcion.html' @'
@if (solicitudes().length > 0) {
  <div class="solicitudes">
    <h3>📝 Solicitudes en línea <span class="contador">{{ pendientes().length }} pendiente(s)</span></h3>

    @for (s of pendientes(); track s.id) {
      <div class="solicitud">
        <div class="datos">
          <strong>{{ s.nombreEquipo }}</strong>
          <small>{{ s.delegado }} · {{ s.correo }}{{ s.telefono ? ' · ' + s.telefono : '' }}</small>
          <small class="jugadores">
            {{ s.jugadores.length }} jugador(es){{ s.jugadores.length ? ': ' : '' }}
            @for (j of s.jugadores; track $index; let ultimo = $last) {
              {{ j.numeroCamiseta !== null ? j.numeroCamiseta + '. ' : '' }}{{ j.nombre }}{{ ultimo ? '' : ', ' }}
            }
          </small>
        </div>
        <div class="acciones">
          <button type="button" class="aprobar" [disabled]="procesandoId() === s.id" (click)="aprobar(s)">Aprobar</button>
          <button type="button" class="rechazar" [disabled]="procesandoId() === s.id" (click)="rechazar(s)">Rechazar</button>
        </div>
      </div>
    } @empty {
      <p class="vacio">No hay solicitudes pendientes.</p>
    }

    @if (historial().length > 0) {
      <button type="button" class="link" (click)="verHistorial.set(!verHistorial())">
        {{ verHistorial() ? 'Ocultar' : 'Ver' }} historial ({{ historial().length }})
      </button>
      @if (verHistorial()) {
        <ul class="historial">
          @for (s of historial(); track s.id) {
            <li>
              <strong>{{ s.nombreEquipo }}</strong> · {{ nombreEstado[s.estado] }} · {{ s.correo }}
              @if (s.motivoRechazo) { <small>({{ s.motivoRechazo }})</small> }
            </li>
          }
        </ul>
      }
    }
  </div>
}
'@

Escribir 'src\app\components\solicitudes-inscripcion\solicitudes-inscripcion.css' @'
.solicitudes {
  margin: 12px 0 16px;
  padding: 14px 16px;
  background: #fffbeb;
  border: 1px solid #fcd34d;
  border-radius: 10px;
}

h3 {
  margin: 0 0 10px;
  font-size: 16px;
}

.contador {
  margin-left: 6px;
  padding: 2px 8px;
  color: #92400e;
  background: #fef3c7;
  border-radius: 999px;
  font-size: 12px;
}

.solicitud {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  padding: 10px 0;
  border-top: 1px solid #fde68a;
}

.datos {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.datos small {
  color: #64748b;
}

.acciones {
  display: flex;
  gap: 6px;
  flex-shrink: 0;
}

button {
  padding: 6px 12px;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
}

.aprobar {
  color: white;
  background: #16a34a;
  border: none;
}

.rechazar {
  color: #b91c1c;
  background: white;
  border: 1px solid #fca5a5;
}

.link {
  margin-top: 6px;
  padding: 0;
  color: #92400e;
  background: none;
  border: none;
  text-decoration: underline;
}

.historial {
  margin: 6px 0 0;
  padding-left: 18px;
  color: #475569;
  font-size: 14px;
}

.vacio {
  margin: 0;
  color: #64748b;
}
'@

Escribir 'src\app\components\solicitudes-inscripcion\solicitudes-inscripcion.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { SolicitudesInscripcion } from './solicitudes-inscripcion';
import { SolicitudInscripcion } from '../../models/inscripcion';

describe('SolicitudesInscripcion', () => {
  let fixture: ComponentFixture<SolicitudesInscripcion>;
  let component: SolicitudesInscripcion;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api/solicitudes-inscripcion';

  const solicitud: SolicitudInscripcion = {
    id: 5, idCampeonato: 3, campeonatoNombre: 'Copa', nombreEquipo: 'Los Halcones', delegado: 'Ana', telefono: '987654321',
    correo: 'ana@gmail.com', jugadores: [{ nombre: 'Juan', numeroCamiseta: 10 }], estado: 'PENDIENTE', motivoRechazo: null,
    idEquipo: null, fechaSolicitud: '2026-12-01T10:00:00', fechaRespuesta: null
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SolicitudesInscripcion],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(SolicitudesInscripcion);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('idCampeonato', 3);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === API).flush([solicitud]);
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('aprobar crea el equipo y avisa al padre', () => {
    const aprobada = vi.fn();
    component.aprobada.subscribe(aprobada);
    component.aprobar(solicitud);
    const req = httpMock.expectOne(`${API}/5/aprobar`);
    expect(req.request.method).toBe('PATCH');
    req.flush({ ...solicitud, estado: 'APROBADA', idEquipo: 12 });

    expect(aprobada).toHaveBeenCalled();
    expect(component.pendientes().length).toBe(0);
  });

  it('rechazar envía el motivo escrito', () => {
    vi.spyOn(window, 'prompt').mockReturnValue('Faltan jugadores');
    component.rechazar(solicitud);
    const req = httpMock.expectOne(`${API}/5/rechazar`);
    expect(req.request.body).toEqual({ motivo: 'Faltan jugadores' });
    req.flush({ ...solicitud, estado: 'RECHAZADA', motivoRechazo: 'Faltan jugadores' });
    expect(component.historial()[0].estado).toBe('RECHAZADA');
  });
});
'@

Escribir 'src\app\components\mis-inscripciones\mis-inscripciones.ts' @'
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
'@

Escribir 'src\app\components\mis-inscripciones\mis-inscripciones.html' @'
@if (inscripciones().length > 0) {
  <h2>Mis inscripciones a campeonatos</h2>
  <ul class="inscripciones">
    @for (s of inscripciones(); track s.id) {
      <li [class]="'estado-' + s.estado.toLowerCase()">
        <div>
          <strong>{{ s.nombreEquipo }}</strong> en
          <a [routerLink]="['/campeonatos', s.idCampeonato]">{{ s.campeonatoNombre }}</a>
          @if (s.motivoRechazo) { <small>Motivo: {{ s.motivoRechazo }}</small> }
        </div>
        <span class="chip">{{ nombreEstado[s.estado] }}</span>
        @if (s.estado === 'PENDIENTE') {
          <button type="button" class="retirar" (click)="retirar(s)">Retirar</button>
        }
      </li>
    }
  </ul>
}
'@

Escribir 'src\app\components\mis-inscripciones\mis-inscripciones.css' @'
h2 {
  margin: 28px 0 12px;
  font-size: 19px;
}

.inscripciones {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

li {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 12px 14px;
  background: white;
  border: 1px solid #dbe3ee;
  border-left: 5px solid #94a3b8;
  border-radius: 10px;
}

li > div {
  flex: 1;
  display: flex;
  flex-direction: column;
}

li a {
  color: #2563eb;
  font-weight: 600;
}

li small {
  color: #b91c1c;
}

.estado-aprobada {
  border-left-color: #16a34a;
}

.estado-pendiente {
  border-left-color: #f59e0b;
}

.estado-rechazada {
  border-left-color: #dc2626;
}

.chip {
  padding: 3px 10px;
  border-radius: 999px;
  background: #f1f5f9;
  font-size: 12px;
  font-weight: 700;
  white-space: nowrap;
}

.retirar {
  padding: 6px 12px;
  color: #b91c1c;
  background: #fee2e2;
  border: none;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
}
'@

Escribir 'src\app\components\campeonato-detalle\campeonato-detalle.ts' @'
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { forkJoin } from 'rxjs';
import { CampeonatoService } from '../../services/campeonato.service';
import { AuthService } from '../../services/auth.service';
import { Campeonato, Equipo, Goleador, Partido, PosicionesGrupo } from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';
import { TablaPosiciones } from '../torneo/tabla-posiciones/tabla-posiciones';
import { ListaPartidos } from '../torneo/lista-partidos/lista-partidos';
import { Llaves } from '../torneo/llaves/llaves';
import { TablaGoleadores } from '../torneo/tabla-goleadores/tabla-goleadores';
import { InscripcionCampeonato } from '../inscripcion-campeonato/inscripcion-campeonato';

type Pestana = 'posiciones' | 'partidos' | 'llaves' | 'goleadores' | 'equipos';

/** Vista pública de un campeonato con pestañas. */
@Component({
  selector: 'app-campeonato-detalle',
  standalone: true,
  imports: [RouterLink, TablaPosiciones, ListaPartidos, Llaves, TablaGoleadores, InscripcionCampeonato],
  templateUrl: './campeonato-detalle.html',
  styleUrl: './campeonato-detalle.css'
})
export class CampeonatoDetalle implements OnInit {
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly route = inject(ActivatedRoute);
  protected readonly auth = inject(AuthService);

  readonly campeonato = signal<Campeonato | null>(null);
  readonly equipos = signal<Equipo[]>([]);
  readonly partidos = signal<Partido[]>([]);
  readonly posiciones = signal<PosicionesGrupo[]>([]);
  readonly goleadores = signal<Goleador[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly pestana = signal<Pestana>('posiciones');

  readonly pestanas: { id: Pestana; titulo: string }[] = [
    { id: 'posiciones', titulo: 'Posiciones' },
    { id: 'partidos', titulo: 'Partidos' },
    { id: 'llaves', titulo: 'Llaves' },
    { id: 'goleadores', titulo: 'Goleadores' },
    { id: 'equipos', titulo: 'Equipos' }
  ];

  readonly jugados = computed(() => this.partidos().filter((p) => p.estado === 'JUGADO').length);

  /** Un equipo se inscribió en línea (modo directo): se actualiza la lista de equipos. */
  recargarEquipos(): void {
    const c = this.campeonato();
    if (!c) return;
    this.campeonatoService.equipos(c.id).subscribe({ next: (lista) => this.equipos.set(lista) });
  }

  ngOnInit(): void {
    const id = Number(this.route.snapshot.paramMap.get('id'));
    forkJoin({
      campeonato: this.campeonatoService.obtener(id),
      equipos: this.campeonatoService.equipos(id),
      partidos: this.campeonatoService.partidos(id),
      posiciones: this.campeonatoService.posiciones(id),
      goleadores: this.campeonatoService.goleadores(id)
    }).subscribe({
      next: (datos) => {
        this.campeonato.set(datos.campeonato);
        this.equipos.set(datos.equipos);
        this.partidos.set(datos.partidos);
        this.posiciones.set(datos.posiciones);
        this.goleadores.set(datos.goleadores);
        if (datos.partidos.length === 0) {
          this.pestana.set('equipos');
        } else if (datos.partidos.some((p) => p.fase !== 'GRUPOS')) {
          this.pestana.set('llaves');
        }
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar el campeonato.'));
        this.loading.set(false);
      }
    });
  }
}
'@

Escribir 'src\app\components\campeonato-detalle\campeonato-detalle.html' @'
<section class="page">
  <a class="back" routerLink="/campeonatos">← Todos los campeonatos</a>

  @if (loading()) {
    <p class="message">Cargando campeonato...</p>
  } @else if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  } @else if (campeonato(); as c) {
    <header class="cabecera">
      <div>
        <h1>{{ c.nombre }}</h1>
        <p class="sub">
          <span class="badge" [class]="'estado-' + c.estado">{{ c.estado }}</span>
          Desde {{ c.fechaInicio }}{{ c.fechaFin ? ' hasta ' + c.fechaFin : '' }}
          · {{ equipos().length }} equipos
          @if (partidos().length) { · {{ jugados() }}/{{ partidos().length }} partidos jugados }
          @if (c.premio) { · Premio S/ {{ c.premio }} }
        </p>
      </div>
      @if (auth.esAdmin()) {
        <a class="admin" [routerLink]="['/admin/campeonatos', c.id, 'gestion']">Gestionar torneo →</a>
      }
    </header>

    @if (c.estado === 'INSCRIPCIONES') {
      <app-inscripcion-campeonato [campeonato]="c" [equiposInscritos]="equipos().length" (equipoInscrito)="recargarEquipos()" />
    }

    @if (c.campeon) {
      <div class="campeon">🏆 Campeón: <strong>{{ c.campeon }}</strong></div>
    }

    <nav class="tabs" role="tablist">
      @for (t of pestanas; track t.id) {
        <button type="button" role="tab" [class.activa]="pestana() === t.id"
                [attr.aria-selected]="pestana() === t.id" (click)="pestana.set(t.id)">
          {{ t.titulo }}
        </button>
      }
    </nav>

    <div class="contenido">
      @switch (pestana()) {
        @case ('posiciones') { <app-tabla-posiciones [grupos]="posiciones()" /> }
        @case ('partidos') { <app-lista-partidos [partidos]="partidos()" /> }
        @case ('llaves') {
          <app-llaves [partidos]="partidos()" [grupos]="posiciones().length" [campeon]="c.campeon" />
        }
        @case ('goleadores') { <app-tabla-goleadores [goleadores]="goleadores()" /> }
        @case ('equipos') {
          <div class="equipos">
            @for (e of equipos(); track e.id) {
              <div class="equipo">
                <h3>{{ e.nombre }} @if (e.grupo) { <span class="grupo">Grupo {{ e.grupo }}</span> }</h3>
                @if (e.delegado) { <p class="delegado">Delegado: {{ e.delegado }}</p> }
                <ul>
                  @for (j of e.jugadores; track j.id) {
                    <li>{{ j.numeroCamiseta !== null ? j.numeroCamiseta + '. ' : '' }}{{ j.nombre }}</li>
                  } @empty {
                    <li class="sin">Sin jugadores registrados</li>
                  }
                </ul>
              </div>
            } @empty {
              <p class="vacio">Aún no hay equipos inscritos.</p>
            }
          </div>
        }
      }
    </div>
  }
</section>
'@

Escribir 'src\app\components\admin-torneo\admin-torneo.ts' @'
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

const SIGUIENTE: Record<Fase, Fase | null> = { GRUPOS: null, CUARTOS: 'SEMIFINAL', SEMIFINAL: 'FINAL', FINAL: null };

/**
 * Gestión de un torneo (/admin/campeonatos/:id/gestion):
 * inscripción de equipos → generar fixture → resultados de grupos → generar llaves → eliminatoria → campeón.
 */
@Component({
  selector: 'app-admin-torneo',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink, TablaPosiciones, ListaPartidos, Llaves, ResultadoForm, SolicitudesInscripcion],
  templateUrl: './admin-torneo.html',
  styleUrl: './admin-torneo.css'
})
export class AdminTorneo implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly route = inject(ActivatedRoute);
  private readonly toast = inject(ToastService);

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

  resultadoGuardado(p: Partido): void {
    this.partidoEditando.set(null);
    const marcador = `${p.local} ${p.golesLocal} - ${p.golesVisitante} ${p.visitante}`;
    this.toast.exito('Resultado guardado', marcador);
    this.cargar();
  }
}
'@

Escribir 'src\app\components\admin-torneo\admin-torneo.html' @'
<section class="page">
  <a class="back" routerLink="/admin/campeonatos">← Administrar campeonatos</a>

  @if (loading()) {
    <p class="message">Cargando torneo...</p>
  } @else if (campeonato(); as c) {
    <header class="cabecera">
      <div>
        <h1>{{ c.nombre }}</h1>
        <p class="sub"><span class="badge" [class]="'estado-' + c.estado">{{ c.estado }}</span> {{ equipos().length }} equipos</p>
      </div>
      <a class="ver" [routerLink]="['/campeonatos', c.id]">Ver página pública →</a>
    </header>

    <ol class="pasos">
      <li [class.hecho]="!enInscripciones()" [class.actual]="enInscripciones()">Inscribir equipos</li>
      <li [class.hecho]="partidos().length > 0" [class.actual]="enInscripciones() && cantidadValida()">Generar fixture</li>
      <li [class.hecho]="hayEliminatoria()" [class.actual]="enCurso() && !hayEliminatoria()">Fase de grupos</li>
      <li [class.hecho]="c.estado === 'FINALIZADO'" [class.actual]="enCurso() && hayEliminatoria()">Eliminatoria</li>
      <li [class.hecho]="c.estado === 'FINALIZADO'">Campeón</li>
    </ol>

    @if (errorMessage()) { <p class="error">{{ errorMessage() }}</p> }

    @if (c.campeon) {
      <div class="campeon">🏆 Campeón: <strong>{{ c.campeon }}</strong></div>
    }

    <!-- ===== 1) Inscripciones ===== -->
    @if (enInscripciones()) {
      <div class="bloque">
        <h2>Equipos inscritos ({{ equipos().length }}/{{ maxEquipos }})</h2>
        <app-solicitudes-inscripcion [idCampeonato]="c.id" (aprobada)="cargar()" />
        <p class="ayuda">
          Para generar el fixture se necesitan 8, 10, 12, 14 o 16 equipos.
          @if (cantidadValida()) { <b class="ok">✔ Con {{ equipos().length }} equipos ya puedes generar el fixture.</b> }
        </p>

        <div class="equipos">
          @for (e of equipos(); track e.id) {
            <div class="equipo">
              <div>
                <strong>{{ e.nombre }}</strong>
                <small>{{ e.jugadores.length }} jugador(es){{ e.delegado ? ' · ' + e.delegado : '' }}{{ e.telefono ? ' · ' + e.telefono : '' }}</small>
              </div>
              @if (retirandoId() === e.id) {
                <span class="acciones">
                  <button type="button" class="danger" (click)="retirar(e)">Sí, retirar</button>
                  <button type="button" class="secondary" (click)="retirandoId.set(null)">No</button>
                </span>
              } @else {
                <button type="button" class="danger-outline" (click)="retirandoId.set(e.id)">Retirar</button>
              }
            </div>
          } @empty {
            <p class="vacio">Aún no hay equipos. Inscribe el primero con el formulario.</p>
          }
        </div>

        @if (equipos().length < maxEquipos) {
          <form class="form-equipo" [formGroup]="equipoForm" (ngSubmit)="inscribir()" novalidate>
            <h3>Inscribir equipo</h3>
            <div class="fila">
              <input type="text" formControlName="nombre" placeholder="Nombre del equipo *" maxlength="100"
                     [class.input-error]="equipoForm.controls.nombre.invalid && equipoForm.controls.nombre.touched" />
              <input type="text" formControlName="delegado" placeholder="Delegado (opcional)" maxlength="100" />
              <input type="tel" formControlName="telefono" placeholder="Teléfono (opcional)" maxlength="20"
                     [class.input-error]="equipoForm.controls.telefono.invalid" />
            </div>
            <div formArrayName="jugadores" class="jugadores">
              <span class="etiqueta">Jugadores (para registrar goleadores)</span>
              @for (fila of jugadores.controls; track fila; let i = $index) {
                <div class="jugador" [formGroupName]="i">
                  <input type="number" formControlName="numeroCamiseta" placeholder="N.º" min="0" max="99" class="num" />
                  <input type="text" formControlName="nombre" placeholder="Nombre del jugador" maxlength="100" />
                  <button type="button" class="quitar" (click)="quitarFila(i)" aria-label="Quitar jugador">✕</button>
                </div>
              }
              <button type="button" class="link" (click)="agregarFila()">+ Agregar jugador</button>
            </div>
            <button type="submit" class="primary" [disabled]="procesando()">
              {{ procesando() ? 'Inscribiendo...' : 'Inscribir equipo' }}
            </button>
          </form>
        }

        <div class="accion-principal">
          @if (confirmandoFixture()) {
            <p class="pregunta">
              Se sortearán los grupos y se crearán los partidos. <b>Las inscripciones se cerrarán.</b> ¿Continuar?
            </p>
            <button type="button" class="primary" [disabled]="procesando()" (click)="generarFixture()">Sí, generar fixture</button>
            <button type="button" class="secondary" (click)="confirmandoFixture.set(false)">Cancelar</button>
          } @else {
            <button type="button" class="primary grande" [disabled]="!cantidadValida() || procesando()"
                    (click)="confirmandoFixture.set(true)">Generar fixture</button>
            @if (!cantidadValida()) {
              <small class="ayuda">Inscribe 8, 10, 12, 14 o 16 equipos para habilitarlo.</small>
            }
          }
        </div>
      </div>
    }

    <!-- ===== 2) Torneo en curso o finalizado ===== -->
    @if (partidos().length > 0) {
      @if (puedeGenerarLlaves()) {
        <div class="accion-principal destacado">
          <p>✔ Terminó la fase de grupos. Ya puedes generar las llaves con los 2 primeros de cada grupo.</p>
          <button type="button" class="primary grande" [disabled]="procesando()" (click)="generarLlaves()">Generar llaves</button>
        </div>
      } @else if (enCurso() && !hayEliminatoria()) {
        <p class="ayuda">Faltan {{ pendientesGrupos() }} partido(s) de grupos para poder generar las llaves.</p>
      }

      @if (partidoEditando(); as p) {
        <app-resultado-form [partido]="p" [local]="equipo(p.idLocal)" [visitante]="equipo(p.idVisitante)"
                            (guardado)="resultadoGuardado($event)" (cancelar)="partidoEditando.set(null)" />
      }

      @if (hayEliminatoria()) {
        <div class="bloque">
          <h2>Llaves</h2>
          <app-llaves [partidos]="partidos()" [grupos]="posiciones().length" [campeon]="c.campeon" />
        </div>
      }

      <div class="dos-columnas">
        <div class="bloque">
          <h2>Partidos</h2>
          <app-lista-partidos [partidos]="partidos()" [editables]="editables()" (editar)="editarPartido($event)" />
        </div>
        <div class="bloque">
          <h2>Posiciones</h2>
          <app-tabla-posiciones [grupos]="posiciones()" />
        </div>
      </div>
    }
  } @else {
    <p class="error">{{ errorMessage() }}</p>
  }
</section>
'@

Escribir 'src\app\components\admin-torneo\admin-torneo.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminTorneo } from './admin-torneo';
import { Campeonato, Equipo, Partido } from '../../models/campeonato';
import { ToastService } from '../../services/toast.service';

describe('AdminTorneo', () => {
  let fixture: ComponentFixture<AdminTorneo>;
  let component: AdminTorneo;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api/campeonatos/3';

  const equipos = (n: number): Equipo[] => Array.from({ length: n }, (_, i) => ({
    id: i + 1, idCampeonato: 3, nombre: `Equipo ${i + 1}`, delegado: null, telefono: null, grupo: null, jugadores: []
  }));

  function responder(campeonato: Partial<Campeonato>, eqs: Equipo[], partidos: Partido[] = []) {
    httpMock.expectOne(API).flush({ id: 3, nombre: 'Copa', fechaInicio: '2026-12-10', fechaFin: null, premio: null,
      estado: 'INSCRIPCIONES', campeon: null, ...campeonato });
    httpMock.expectOne(`${API}/equipos`).flush(eqs);
    httpMock.expectOne(`${API}/partidos`).flush(partidos);
    httpMock.expectOne(`${API}/posiciones`).flush([]);
  }

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminTorneo],
      providers: [
        provideRouter([]), provideHttpClient(), provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap({ id: '3' }) } } }
      ]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminTorneo);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => {
    // Panel de solicitudes en línea (componente hijo): se responde vacío
    httpMock.match((r) => r.url.endsWith('/solicitudes-inscripcion')).forEach((r) => r.flush([]));
    httpMock.verify();
  });

  it('con 7 equipos no habilita el fixture; con 8 sí', () => {
    responder({}, equipos(7));
    expect(component.cantidadValida()).toBe(false);
    component.equipos.set(equipos(8));
    expect(component.cantidadValida()).toBe(true);
  });

  it('inscribe un equipo ignorando las filas de jugador vacías', () => {
    responder({}, equipos(2));
    component.equipoForm.patchValue({ nombre: 'Halcones', delegado: '', telefono: '987654321' });
    component.jugadores.at(0).patchValue({ nombre: 'Pedro', numeroCamiseta: 9 });

    component.inscribir();
    const req = httpMock.expectOne(`${API}/equipos`);
    expect(req.request.body).toEqual({
      nombre: 'Halcones', delegado: null, telefono: '987654321',
      jugadores: [{ nombre: 'Pedro', numeroCamiseta: 9 }]
    });
    req.flush({ ...equipos(1)[0], id: 50, nombre: 'Halcones', jugadores: [{ id: 1, nombre: 'Pedro', numeroCamiseta: 9 }] });
    expect(component.equipos().length).toBe(3);
  });

  it('muestra el 409 del backend al generar el fixture', async () => {
    responder({}, equipos(8));
    component.generarFixture();
    httpMock.expectOne(`${API}/fixture`).flush(
      { status: 409, mensaje: 'El fixture de este campeonato ya fue generado' },
      { status: 409, statusText: 'Conflict' }
    );
    await fixture.whenStable();
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.tipo).toBe('error');
    expect(toast.detalle).toContain('ya fue generado');
  });

  it('solo deja editar la ronda abierta y habilita las llaves al terminar los grupos', () => {
    const base = { idCampeonato: 3, jornada: 1, llave: null, idLocal: 1, local: 'A', idVisitante: 2, visitante: 'B',
      golesLocal: 1, golesVisitante: 0, penalesLocal: null, penalesVisitante: null, estado: 'JUGADO' as const,
      idGanador: 1, ganador: 'A', goles: [] };
    responder({ estado: 'EN_CURSO' }, equipos(8), [
      { ...base, id: 1, fase: 'GRUPOS', grupo: 'A' },
      { ...base, id: 2, fase: 'GRUPOS', grupo: 'B' }
    ]);
    expect(component.puedeGenerarLlaves()).toBe(true);
    expect([...component.editables()]).toEqual([1, 2]);

    component.partidos.update((ps) => [...ps,
      { ...base, id: 3, fase: 'SEMIFINAL', grupo: null, jornada: null, llave: 1, estado: 'PENDIENTE', golesLocal: null, golesVisitante: null, idGanador: null, ganador: null }]);
    expect(component.puedeGenerarLlaves()).toBe(false);
    expect([...component.editables()]).toEqual([3]);
  });
});
'@

Escribir 'src\app\components\mis-reservas\mis-reservas.ts' @'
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

/**
 * "Mis reservas" del cliente que entró con Google.
 * Próximas arriba (con botón Cancelar si aún no empiezan) e historial abajo.
 */
@Component({
  selector: 'app-mis-reservas',
  standalone: true,
  imports: [RouterLink, PagoYape, MisInscripciones],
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
'@

Escribir 'src\app\components\mis-reservas\mis-reservas.html' @'
<section class="page">
  <header class="page-header">
    <div class="saludo">
      @if (auth.usuario()?.foto; as foto) {
        <img class="avatar" [src]="foto" alt="" referrerpolicy="no-referrer" />
      }
      <div>
        <h1>Mis reservas</h1>
        <p class="intro">{{ auth.usuario()?.nombre }} · {{ auth.usuario()?.email }}</p>
      </div>
    </div>
    <a class="primary-button" routerLink="/reservar">+ Nueva reserva</a>
  </header>

  @if (cargando()) {
    <p class="message">Cargando tus reservas...</p>
  } @else if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  } @else if (reservas().length === 0) {
    <div class="vacio">
      <p>Aún no tienes reservas.</p>
      <a class="primary-button" routerLink="/reservar">Reservar mi primera cancha</a>
    </div>
  } @else {
    <h2>Próximas</h2>
    @if (proximas().length === 0) {
      <p class="message">No tienes reservas próximas.</p>
    } @else {
      @if (totalPorPagar() > 0) {
        <p class="aviso">
          Tienes <strong>S/ {{ totalPorPagar() }}</strong> pendientes de pago. Paga ahora con <strong>Yape</strong>
          o en el recinto antes de jugar.
        </p>
      }
      <div class="tarjetas">
        @for (r of proximas(); track r.id) {
          <article class="tarjeta">
            <div class="tarjeta-top">
              <strong>{{ r.canchaNombre }}</strong>
              <span class="chip" [class]="r.metodoPago ? 'pagada' : r.estadoReserva.toLowerCase()">{{ etiqueta(r) }}</span>
            </div>
            <p class="cuando">{{ r.fechaReserva }} · {{ hhmm(r.horaInicio) }}–{{ hhmm(r.horaFin) }}</p>
            <p class="monto">S/ {{ r.totalPago }} <small>· Reserva #{{ r.id }}</small></p>
            <div class="botones">
              @if (sePuedePagar(r) && pagandoId() !== r.id) {
                <button type="button" class="yape" (click)="pagandoId.set(r.id)">Pagar con Yape</button>
              }
              @if (r.metodoPago !== 'YAPE') {
                <button type="button" class="danger" [disabled]="cancelando() === r.id" (click)="cancelar(r)">
                  {{ cancelando() === r.id ? 'Cancelando...' : 'Cancelar' }}
                </button>
              }
            </div>
            @if (pagandoId() === r.id) {
              <app-pago-yape [reserva]="r" (pagada)="alPagar($event)" (cerrar)="pagandoId.set(null)" />
            }
          </article>
        }
      </div>
    }

    @if (historial().length > 0) {
      <h2>Historial</h2>
      <div class="tabla-wrap">
        <table class="tabla">
          <thead>
            <tr><th>#</th><th>Cancha</th><th>Fecha</th><th>Horario</th><th>Total</th><th>Estado</th></tr>
          </thead>
          <tbody>
            @for (r of historial(); track r.id) {
              <tr [class.cancelada]="r.estadoReserva === 'CANCELADA'">
                <td>{{ r.id }}</td>
                <td>{{ r.canchaNombre }}</td>
                <td>{{ r.fechaReserva }}</td>
                <td>{{ hhmm(r.horaInicio) }}–{{ hhmm(r.horaFin) }}</td>
                <td>S/ {{ r.totalPago }}</td>
                <td>{{ etiqueta(r) }}</td>
              </tr>
            }
          </tbody>
        </table>
      </div>
    }
  }

  <app-mis-inscripciones />
</section>
'@

Escribir 'src\app\components\mis-reservas\mis-reservas.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { MisReservas } from './mis-reservas';
import { Reserva } from '../../models/reserva';

describe('MisReservas', () => {
  let fixture: ComponentFixture<MisReservas>;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/mis-reservas';

  const reserva = (id: number, fecha: string, estado: Reserva['estadoReserva']): Reserva => ({
    id, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana', clienteTelefono: null,
    fechaReserva: fecha, horaInicio: '18:00:00', horaFin: '19:00:00', totalPago: 80, estadoReserva: estado
  });

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [MisReservas],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(MisReservas);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => {
    // Sección "Mis inscripciones" (componente hijo): se responde vacía
    httpMock.match((r) => r.url.endsWith('/mis-inscripciones')).forEach((r) => r.flush([]));
    httpMock.verify();
  });

  it('separa próximas e historial y suma lo pendiente de pago', async () => {
    httpMock.expectOne(URL).flush([
      reserva(1, '2099-01-01', 'PENDIENTE'),
      reserva(2, '2099-01-02', 'CONFIRMADA'),
      reserva(3, '2000-01-01', 'CONFIRMADA'),
      reserva(4, '2099-01-03', 'CANCELADA')
    ]);
    await fixture.whenStable();

    const c = fixture.componentInstance;
    expect(c.proximas().map((r) => r.id)).toEqual([1, 2]);
    expect(c.historial().map((r) => r.id)).toEqual([4, 3]);
    expect(c.totalPorPagar()).toBe(80);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Pendiente de pago');
  });

  it('cancelar actualiza la tarjeta sin recargar todo', async () => {
    httpMock.expectOne(URL).flush([reserva(1, '2099-01-01', 'PENDIENTE')]);
    await fixture.whenStable();
    vi.spyOn(window, 'confirm').mockReturnValue(true);

    const c = fixture.componentInstance;
    c.cancelar(c.proximas()[0]);
    const req = httpMock.expectOne(`${URL}/1/cancelar`);
    expect(req.request.method).toBe('PATCH');
    req.flush(reserva(1, '2099-01-01', 'CANCELADA'));

    expect(c.proximas().length).toBe(0);
    expect(c.historial()[0].estadoReserva).toBe('CANCELADA');
  });

  it('sin reservas invita a reservar', async () => {
    httpMock.expectOne(URL).flush([]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Aún no tienes reservas');
  });

  it('una reserva pendiente ofrece "Pagar con Yape" y al pagarse queda como pagada', async () => {
    httpMock.expectOne(URL).flush([reserva(1, '2099-01-01', 'PENDIENTE')]);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    const boton = html.querySelector<HTMLButtonElement>('button.yape');
    expect(boton?.textContent).toContain('Pagar con Yape');

    const c = fixture.componentInstance;
    c.alPagar({ ...reserva(1, '2099-01-01', 'CONFIRMADA'), metodoPago: 'YAPE' });
    await fixture.whenStable();

    expect(c.etiqueta(c.proximas()[0])).toBe('Pagada con Yape');
    expect(c.totalPorPagar()).toBe(0);
    expect(html.querySelector('button.danger')).toBeNull(); // pagada con Yape: no se cancela desde la web
  });
});
'@

Write-Host "`nListo: 25 archivos escritos." -ForegroundColor Cyan
