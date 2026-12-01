# Fase 7 frontend (comunicados en inicio y administracion; rutas admin con carga diferida): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase7-frontend.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\package.json")) { Write-Host "No encuentro $base\package.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\app\models\comunicado.ts' @'
/** Tipos de comunicado (TipoComunicado.java). Definen el icono y el color. */
export type TipoComunicado = 'AVISO' | 'TORNEO' | 'CANCHA' | 'PROMOCION';

export const TIPOS_COMUNICADO: { valor: TipoComunicado; nombre: string; icono: string }[] = [
  { valor: 'AVISO', nombre: 'Aviso', icono: '📢' },
  { valor: 'TORNEO', nombre: 'Torneo', icono: '🏆' },
  { valor: 'CANCHA', nombre: 'Cancha', icono: '⚽' },
  { valor: 'PROMOCION', nombre: 'Promoción', icono: '🎉' }
];

export function iconoComunicado(tipo: TipoComunicado): string {
  return TIPOS_COMUNICADO.find((t) => t.valor === tipo)?.icono ?? '📢';
}

/** Respuesta del backend (ComunicadoResponse.java). */
export interface Comunicado {
  id: number;
  titulo: string;
  contenido: string;
  tipo: TipoComunicado;
  fijado: boolean;
  /** true = lo publicó el sistema (aviso automático). */
  automatico: boolean;
  /** "yyyy-MM-ddTHH:mm:ss" */
  fechaPublicacion: string;
  venceEl: string | null;
  /** Ruta interna para "Ver más" (ej. /campeonatos/5). */
  enlace: string | null;
  vigente: boolean;
}

/** Cuerpo de POST y PUT (ComunicadoRequest.java). */
export interface ComunicadoRequest {
  titulo: string;
  contenido: string;
  tipo: TipoComunicado;
  fijado: boolean;
  venceEl: string | null;
  enlace: string | null;
}
'@

Escribir 'src\app\services\comunicado.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { PageResponse } from '../models/page-response';
import { Comunicado, ComunicadoRequest } from '../models/comunicado';

@Injectable({
  providedIn: 'root'
})
export class ComunicadoService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/comunicados`;

  /** GET /api/comunicados → vigentes, fijados primero. Público. */
  vigentes(): Observable<Comunicado[]> {
    return this.http.get<Comunicado[]>(this.apiUrl);
  }

  /** GET /api/comunicados/todos → incluye vencidos y automáticos. Solo ADMIN. */
  todos(page = 0, size = 100): Observable<PageResponse<Comunicado>> {
    const params = new HttpParams().set('page', page).set('size', size);
    return this.http.get<PageResponse<Comunicado>>(`${this.apiUrl}/todos`, { params });
  }

  crear(comunicado: ComunicadoRequest): Observable<Comunicado> {
    return this.http.post<Comunicado>(this.apiUrl, comunicado);
  }

  actualizar(id: number, comunicado: ComunicadoRequest): Observable<Comunicado> {
    return this.http.put<Comunicado>(`${this.apiUrl}/${id}`, comunicado);
  }

  /** PATCH /api/comunicados/{id}/fijado → solo cambia si va fijado arriba. */
  fijar(id: number, fijado: boolean): Observable<Comunicado> {
    return this.http.patch<Comunicado>(`${this.apiUrl}/${id}/fijado`, { fijado });
  }

  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}
'@

Escribir 'src\app\services\comunicado.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComunicadoService } from './comunicado.service';

describe('ComunicadoService', () => {
  let service: ComunicadoService;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/comunicados';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ComunicadoService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('fijar hace PATCH solo con { fijado }', () => {
    service.fijar(3, true).subscribe();
    const req = httpMock.expectOne(`${URL}/3/fijado`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ fijado: true });
    req.flush({});
  });

  it('todos pide la ruta de administración con paginación', () => {
    service.todos().subscribe();
    const req = httpMock.expectOne((r) => r.url === `${URL}/todos`);
    expect(req.request.params.get('size')).toBe('100');
    req.flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  });
});
'@

Escribir 'src\app\components\comunicados-inicio\comunicados-inicio.ts' @'
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { ComunicadoService } from '../../services/comunicado.service';
import { Comunicado, iconoComunicado } from '../../models/comunicado';

/**
 * Comunicados vigentes en la página de inicio (GET /api/comunicados, público).
 * Muestra 3 y permite desplegar el resto. Si no hay comunicados o el backend no responde, no se muestra nada.
 */
@Component({
  selector: 'app-comunicados-inicio',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './comunicados-inicio.html',
  styleUrl: './comunicados-inicio.css'
})
export class ComunicadosInicio implements OnInit {
  private readonly servicio = inject(ComunicadoService);

  readonly comunicados = signal<Comunicado[]>([]);
  readonly verTodos = signal(false);
  readonly visibles = computed(() => (this.verTodos() ? this.comunicados() : this.comunicados().slice(0, 3)));

  protected readonly icono = iconoComunicado;

  ngOnInit(): void {
    this.servicio.vigentes().subscribe({
      next: (lista) => this.comunicados.set(lista),
      error: () => this.comunicados.set([])
    });
  }

  /** "2026-12-01T10:30:00" → "1 dic." */
  fecha(valor: string): string {
    const d = new Date(valor);
    return Number.isNaN(d.getTime()) ? '' : d.toLocaleDateString('es-PE', { day: 'numeric', month: 'short' });
  }

  /** Separa la ruta y los parámetros de un enlace interno ("/reservar?cancha=2"). */
  ruta(enlace: string): string {
    return enlace.split('?')[0];
  }

  parametros(enlace: string): Record<string, string> {
    const consulta = enlace.split('?')[1];
    return consulta ? Object.fromEntries(new URLSearchParams(consulta)) : {};
  }
}
'@

Escribir 'src\app\components\comunicados-inicio\comunicados-inicio.html' @'
@if (comunicados().length > 0) {
  <section class="comunicados">
    <h2>📣 Comunicados</h2>
    <div class="lista">
      @for (c of visibles(); track c.id) {
        <article class="comunicado" [class]="'tipo-' + c.tipo.toLowerCase()" [class.fijado]="c.fijado">
          <span class="icono" aria-hidden="true">{{ icono(c.tipo) }}</span>
          <div class="cuerpo">
            <div class="cabecera">
              <strong>{{ c.titulo }}</strong>
              @if (c.fijado) {
                <span class="pin">📌 Fijado</span>
              }
            </div>
            <p>{{ c.contenido }}</p>
            <div class="pie">
              <small>{{ fecha(c.fechaPublicacion) }}{{ c.automatico ? ' · aviso automático' : '' }}</small>
              @if (c.enlace) {
                <a [routerLink]="ruta(c.enlace)" [queryParams]="parametros(c.enlace)">Ver más →</a>
              }
            </div>
          </div>
        </article>
      }
    </div>
    @if (comunicados().length > 3) {
      <button type="button" class="ver-todos" (click)="verTodos.set(!verTodos())">
        {{ verTodos() ? 'Ver menos' : 'Ver los ' + comunicados().length + ' comunicados' }}
      </button>
    }
  </section>
}
'@

Escribir 'src\app\components\comunicados-inicio\comunicados-inicio.css' @'
.comunicados {
  margin: 28px 0 8px;
}

.comunicados h2 {
  margin: 0 0 12px;
  font-size: 20px;
  color: #1f2937;
}

.lista {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
  gap: 12px;
}

.comunicado {
  display: flex;
  gap: 12px;
  padding: 14px 16px;
  background: white;
  border: 1px solid #e2e8f0;
  border-left: 5px solid #2563eb;
  border-radius: 10px;
  box-shadow: 0 2px 8px #0f172a0d;
}

.comunicado.fijado {
  background: #fffdf5;
}

.tipo-torneo {
  border-left-color: #f59e0b;
}

.tipo-cancha {
  border-left-color: #dc2626;
}

.tipo-promocion {
  border-left-color: #7c3aed;
}

.icono {
  font-size: 24px;
  line-height: 1;
}

.cuerpo {
  flex: 1;
  min-width: 0;
}

.cabecera {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 8px;
  color: #1f2937;
}

.pin {
  flex-shrink: 0;
  padding: 2px 8px;
  color: #92400e;
  background: #fef3c7;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 700;
}

.cuerpo p {
  margin: 6px 0;
  color: #475569 !important;
  font-size: 14px;
  white-space: pre-line;
}

.pie {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
}

.pie small {
  color: #94a3b8;
}

.pie a {
  color: #2563eb;
  font-weight: 600;
  text-decoration: none;
}

.ver-todos {
  margin-top: 10px;
  padding: 8px 14px;
  color: #1e3a8a;
  background: #e0e7ff;
  border: none;
  border-radius: 8px;
  font-weight: 600;
  cursor: pointer;
}
'@

Escribir 'src\app\components\comunicados-inicio\comunicados-inicio.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComunicadosInicio } from './comunicados-inicio';
import { Comunicado } from '../../models/comunicado';

describe('ComunicadosInicio', () => {
  let fixture: ComponentFixture<ComunicadosInicio>;
  let httpMock: HttpTestingController;

  const comunicado = (id: number, titulo: string, fijado = false): Comunicado => ({
    id, titulo, contenido: 'Detalle', tipo: 'TORNEO', fijado, automatico: true,
    fechaPublicacion: '2026-12-01T10:00:00', venceEl: null, enlace: '/campeonatos/5', vigente: true
  });

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [ComunicadosInicio],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(ComunicadosInicio);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('muestra 3 comunicados y despliega el resto', async () => {
    httpMock.expectOne('http://localhost:8080/api/comunicados').flush([
      comunicado(1, '🏆 Los Halcones FC es campeón', true), comunicado(2, 'Uno'), comunicado(3, 'Dos'), comunicado(4, 'Tres')
    ]);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;

    expect(html.querySelectorAll('.comunicado').length).toBe(3);
    expect(html.querySelector('.pin')?.textContent).toContain('Fijado');
    fixture.componentInstance.verTodos.set(true);
    await fixture.whenStable();
    expect(html.querySelectorAll('.comunicado').length).toBe(4);
  });

  it('sin comunicados no ocupa espacio en la portada', async () => {
    httpMock.expectOne('http://localhost:8080/api/comunicados').flush([]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('.comunicados')).toBeNull();
  });

  it('separa la ruta y los parámetros del enlace', () => {
    const c = fixture.componentInstance;
    expect(c.ruta('/reservar?cancha=2')).toBe('/reservar');
    expect(c.parametros('/reservar?cancha=2')).toEqual({ cancha: '2' });
    httpMock.expectOne('http://localhost:8080/api/comunicados').flush([]);
  });
});
'@

Escribir 'src\app\components\admin-comunicados\admin-comunicados.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ComunicadoService } from '../../services/comunicado.service';
import { ToastService } from '../../services/toast.service';
import { Comunicado, ComunicadoRequest, TIPOS_COMUNICADO, TipoComunicado, iconoComunicado } from '../../models/comunicado';
import { hoyISO } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';

/**
 * Administración de comunicados (solo ADMIN): publicar, editar, fijar y eliminar.
 * También lista los avisos automáticos que publica el sistema (campeonatos, canchas).
 */
@Component({
  selector: 'app-admin-comunicados',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './admin-comunicados.html',
  styleUrl: './admin-comunicados.css'
})
export class AdminComunicados implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly servicio = inject(ComunicadoService);
  private readonly toast = inject(ToastService);

  readonly tipos = TIPOS_COMUNICADO;
  readonly hoy = hoyISO();

  readonly comunicados = signal<Comunicado[]>([]);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');
  readonly guardando = signal(false);
  readonly editandoId = signal<number | null>(null);
  readonly confirmandoId = signal<number | null>(null);

  readonly form = this.fb.nonNullable.group({
    titulo: ['', [Validators.required, Validators.maxLength(120)]],
    contenido: ['', [Validators.required, Validators.maxLength(1000)]],
    tipo: ['AVISO' as TipoComunicado, [Validators.required]],
    fijado: [false],
    venceEl: [''],
    enlace: ['', [Validators.maxLength(200), Validators.pattern(/^(\/[A-Za-z0-9/_\-?=&.]*)?$/)]]
  });

  protected readonly icono = iconoComunicado;

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.cargando.set(true);
    this.servicio.todos().subscribe({
      next: (pagina) => {
        this.comunicados.set(pagina.contenido);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar los comunicados.'));
        this.cargando.set(false);
      }
    });
  }

  guardar(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const v = this.form.getRawValue();
    const solicitud: ComunicadoRequest = {
      titulo: v.titulo.trim(),
      contenido: v.contenido.trim(),
      tipo: v.tipo,
      fijado: v.fijado,
      venceEl: v.venceEl || null,
      enlace: v.enlace.trim() || null
    };
    const id = this.editandoId();
    const peticion = id ? this.servicio.actualizar(id, solicitud) : this.servicio.crear(solicitud);

    this.guardando.set(true);
    peticion.subscribe({
      next: (guardado) => {
        this.guardando.set(false);
        this.toast.exito(id ? 'Comunicado actualizado' : 'Comunicado publicado', guardado.titulo);
        this.limpiar();
        this.cargar();
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        this.toast.error('No se pudo guardar el comunicado', mensajeDeError(err, 'Revisa los datos.'));
      }
    });
  }

  editar(c: Comunicado): void {
    this.editandoId.set(c.id);
    this.form.setValue({
      titulo: c.titulo,
      contenido: c.contenido,
      tipo: c.tipo,
      fijado: c.fijado,
      venceEl: c.venceEl && c.venceEl >= this.hoy ? c.venceEl : '',
      enlace: c.enlace ?? ''
    });
    globalThis.scrollTo?.({ top: 0, behavior: 'smooth' });
  }

  limpiar(): void {
    this.editandoId.set(null);
    this.form.reset({ titulo: '', contenido: '', tipo: 'AVISO', fijado: false, venceEl: '', enlace: '' });
  }

  fijar(c: Comunicado): void {
    this.servicio.fijar(c.id, !c.fijado).subscribe({
      next: (actualizado) => {
        this.comunicados.update((lista) => lista.map((x) => (x.id === actualizado.id ? actualizado : x)));
        this.toast.info(actualizado.fijado ? 'Comunicado fijado arriba' : 'Comunicado desfijado', actualizado.titulo);
      },
      error: (err: HttpErrorResponse) => this.toast.error('No se pudo cambiar', mensajeDeError(err, 'Intenta nuevamente.'))
    });
  }

  eliminar(c: Comunicado): void {
    this.servicio.eliminar(c.id).subscribe({
      next: () => {
        this.comunicados.update((lista) => lista.filter((x) => x.id !== c.id));
        this.confirmandoId.set(null);
        if (this.editandoId() === c.id) this.limpiar();
        this.toast.exito('Comunicado eliminado', c.titulo);
      },
      error: (err: HttpErrorResponse) => {
        this.confirmandoId.set(null);
        this.toast.error('No se pudo eliminar', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  invalido(campo: 'titulo' | 'contenido' | 'enlace'): boolean {
    const control = this.form.controls[campo];
    return control.invalid && control.touched;
  }

  /** "2026-12-01T10:30:00" → "01/12/2026 10:30" */
  fecha(valor: string): string {
    const d = new Date(valor);
    return Number.isNaN(d.getTime())
      ? valor
      : d.toLocaleString('es-PE', { day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' });
  }
}
'@

Escribir 'src\app\components\admin-comunicados\admin-comunicados.html' @'
<section class="page">
  <a class="back" routerLink="/admin">← Panel de administración</a>
  <h1>Comunicados</h1>
  <p class="intro">
    Lo que publiques aparece en la página de inicio. El sistema también publica <strong>avisos automáticos</strong>
    cuando se abre un campeonato, empieza el fixture o las eliminatorias, hay campeón o una cancha entra en mantenimiento.
  </p>

  <form class="formulario" [formGroup]="form" (ngSubmit)="guardar()" novalidate>
    <h2>{{ editandoId() ? 'Editar comunicado #' + editandoId() : 'Nuevo comunicado' }}</h2>

    <label for="titulo">Título</label>
    <input id="titulo" type="text" maxlength="120" formControlName="titulo" placeholder="Ej. Horario especial por feriado"
           [class.input-error]="invalido('titulo')" />
    @if (invalido('titulo')) {
      <small class="field-error">El título es obligatorio (máx. 120 caracteres).</small>
    }

    <label for="contenido">Contenido</label>
    <textarea id="contenido" rows="3" maxlength="1000" formControlName="contenido"
              [class.input-error]="invalido('contenido')"></textarea>
    <small class="contador">{{ form.controls.contenido.value.length }}/1000</small>
    @if (invalido('contenido')) {
      <small class="field-error">El contenido es obligatorio.</small>
    }

    <div class="fila">
      <div>
        <label for="tipo">Tipo</label>
        <select id="tipo" formControlName="tipo">
          @for (t of tipos; track t.valor) {
            <option [value]="t.valor">{{ t.icono }} {{ t.nombre }}</option>
          }
        </select>
      </div>
      <div>
        <label for="venceEl">Mostrar hasta (opcional)</label>
        <input id="venceEl" type="date" formControlName="venceEl" [min]="hoy" />
      </div>
      <div>
        <label for="enlace">Enlace "Ver más" (opcional)</label>
        <input id="enlace" type="text" formControlName="enlace" placeholder="/reservar o /campeonatos/1"
               [class.input-error]="invalido('enlace')" />
        @if (invalido('enlace')) {
          <small class="field-error">Debe ser una ruta interna que empiece con /.</small>
        }
      </div>
    </div>

    <label class="check"><input type="checkbox" formControlName="fijado" /> 📌 Fijar arriba en la portada</label>

    <div class="botones">
      <button type="submit" class="primario" [disabled]="guardando()">
        {{ guardando() ? 'Guardando...' : (editandoId() ? 'Guardar cambios' : 'Publicar') }}
      </button>
      @if (editandoId()) {
        <button type="button" class="secundario" (click)="limpiar()">Cancelar edición</button>
      }
    </div>
  </form>

  @if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  }

  @if (cargando()) {
    <p class="message">Cargando comunicados...</p>
  } @else {
    <div class="lista">
      @for (c of comunicados(); track c.id) {
        <article class="item" [class.vencido]="!c.vigente">
          <span class="icono">{{ icono(c.tipo) }}</span>
          <div class="cuerpo">
            <div class="cabecera">
              <strong>{{ c.titulo }}</strong>
              <span class="etiquetas">
                @if (c.fijado) { <span class="etq fijado">📌 Fijado</span> }
                @if (c.automatico) { <span class="etq auto">Automático</span> }
                @if (!c.vigente) { <span class="etq vencido">Vencido</span> }
              </span>
            </div>
            <p>{{ c.contenido }}</p>
            <small>
              {{ fecha(c.fechaPublicacion) }}{{ c.venceEl ? ' · hasta ' + c.venceEl : '' }}{{ c.enlace ? ' · ' + c.enlace : '' }}
            </small>
          </div>
          <div class="acciones">
            @if (confirmandoId() === c.id) {
              <span class="pregunta">¿Eliminar?</span>
              <button type="button" class="peligro" (click)="eliminar(c)">Sí</button>
              <button type="button" class="secundario" (click)="confirmandoId.set(null)">No</button>
            } @else {
              <button type="button" class="secundario" (click)="fijar(c)">{{ c.fijado ? 'Desfijar' : 'Fijar' }}</button>
              <button type="button" class="secundario" (click)="editar(c)">Editar</button>
              <button type="button" class="peligro-outline" (click)="confirmandoId.set(c.id)">Eliminar</button>
            }
          </div>
        </article>
      } @empty {
        <p class="message">Aún no hay comunicados.</p>
      }
    </div>
  }
</section>
'@

Escribir 'src\app\components\admin-comunicados\admin-comunicados.css' @'
.page {
  max-width: 1000px;
  margin: 32px auto;
  padding: 0 20px 40px;
  color: #1f2937;
}

.back {
  color: #2563eb;
  text-decoration: none;
  font-weight: 600;
}

.intro {
  color: #64748b;
}

.formulario {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin: 18px 0 24px;
  padding: 18px;
  background: white;
  border: 1px solid #dbe3ee;
  border-radius: 12px;
}

.formulario h2 {
  margin: 0 0 6px;
  font-size: 18px;
}

label {
  font-weight: 600;
  margin-top: 6px;
}

input[type='text'],
input[type='date'],
textarea,
select {
  width: 100%;
  box-sizing: border-box;
  padding: 9px 11px;
  border: 1px solid #cbd5e1;
  border-radius: 8px;
  font: inherit;
}

.fila {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: 12px;
}

.check {
  display: flex;
  align-items: center;
  gap: 8px;
}

.contador {
  align-self: flex-end;
  color: #94a3b8;
}

.input-error {
  border-color: #dc2626 !important;
}

.field-error {
  color: #b91c1c;
}

.botones {
  display: flex;
  gap: 10px;
  margin-top: 10px;
}

button {
  padding: 8px 14px;
  border-radius: 8px;
  font-weight: 600;
  cursor: pointer;
}

.primario {
  color: white;
  background: #2563eb;
  border: none;
}

.primario:disabled {
  background: #93c5fd;
}

.secundario {
  color: #1e3a8a;
  background: #e0e7ff;
  border: none;
}

.peligro {
  color: white;
  background: #dc2626;
  border: none;
}

.peligro-outline {
  color: #b91c1c;
  background: white;
  border: 1px solid #fca5a5;
}

.lista {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.item {
  display: flex;
  gap: 12px;
  align-items: flex-start;
  padding: 14px;
  background: white;
  border: 1px solid #e2e8f0;
  border-radius: 10px;
}

.item.vencido {
  opacity: 0.55;
}

.icono {
  font-size: 22px;
}

.cuerpo {
  flex: 1;
  min-width: 0;
}

.cuerpo p {
  margin: 4px 0;
  color: #475569;
  white-space: pre-line;
}

.cuerpo small {
  color: #94a3b8;
}

.cabecera {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  flex-wrap: wrap;
}

.etiquetas {
  display: flex;
  gap: 6px;
}

.etq {
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 700;
}

.etq.fijado {
  color: #92400e;
  background: #fef3c7;
}

.etq.auto {
  color: #1e3a8a;
  background: #dbeafe;
}

.etq.vencido {
  color: #475569;
  background: #e2e8f0;
}

.acciones {
  display: flex;
  gap: 6px;
  align-items: center;
  flex-wrap: wrap;
  justify-content: flex-end;
}

.pregunta {
  font-weight: 600;
  color: #b91c1c;
}

.message {
  color: #64748b;
}

.error {
  color: #b91c1c;
  font-weight: 600;
}
'@

Escribir 'src\app\components\admin-comunicados\admin-comunicados.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminComunicados } from './admin-comunicados';
import { Comunicado } from '../../models/comunicado';

describe('AdminComunicados', () => {
  let fixture: ComponentFixture<AdminComunicados>;
  let component: AdminComunicados;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/comunicados';

  const aviso: Comunicado = {
    id: 1, titulo: 'La Bombonera en mantenimiento', contenido: 'No recibe reservas', tipo: 'CANCHA', fijado: false,
    automatico: true, fechaPublicacion: '2026-12-01T10:00:00', venceEl: null, enlace: '/reservar', vigente: true
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminComunicados],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminComunicados);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === `${URL}/todos`).flush({
      contenido: [aviso], pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('lista los avisos automáticos con su etiqueta', () => {
    expect((fixture.nativeElement as HTMLElement).querySelector('.etq.auto')?.textContent).toContain('Automático');
  });

  it('no publica si falta el título o el contenido', () => {
    component.guardar();
    httpMock.expectNone(URL);
    expect(component.invalido('titulo')).toBe(true);
  });

  it('publica con los datos limpios (vacíos → null) y recarga la lista', () => {
    component.form.setValue({ titulo: ' Feriado ', contenido: 'Abrimos de 10 a 20', tipo: 'AVISO', fijado: true, venceEl: '', enlace: '' });
    component.guardar();
    const req = httpMock.expectOne(URL);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ titulo: 'Feriado', contenido: 'Abrimos de 10 a 20', tipo: 'AVISO', fijado: true, venceEl: null, enlace: null });
    req.flush({ ...aviso, id: 2, titulo: 'Feriado', automatico: false });
    httpMock.expectOne((r) => r.url === `${URL}/todos`).flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  });

  it('fijar invierte el estado con PATCH', () => {
    component.fijar(aviso);
    const req = httpMock.expectOne(`${URL}/1/fijado`);
    expect(req.request.body).toEqual({ fijado: true });
    req.flush({ ...aviso, fijado: true });
    expect(component.comunicados()[0].fijado).toBe(true);
  });
});
'@

Escribir 'src\app\components\home\home.ts' @'
import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { DisponibilidadHoy } from '../disponibilidad-hoy/disponibilidad-hoy';
import { ComunicadosInicio } from '../comunicados-inicio/comunicados-inicio';
import { RECINTO } from '../../recinto.config';

@Component({
  selector: 'app-home',
  standalone: true,
  imports: [RouterLink, DisponibilidadHoy, ComunicadosInicio],
  templateUrl: './home.html',
  styleUrl: './home.css'
})
export class Home {
  protected readonly recinto = RECINTO;
}
'@

Escribir 'src\app\components\home\home.html' @'
<main class="home">
  <h1>Sistema de Gestión de Canchas</h1>
  <p class="recinto">📍 {{ recinto.nombre }} · {{ recinto.direccion }}, {{ recinto.distrito }} · {{ recinto.horario }}</p>
  <p>Consulta las canchas, reserva un horario libre y sigue los campeonatos del recinto.</p>
  <div class="accesos">
    <a class="link-button" routerLink="/canchas">Ver canchas →</a>
    <a class="link-button verde" routerLink="/reservar">Reservar un horario →</a>
    <a class="link-button ambar" routerLink="/campeonatos">Campeonatos →</a>
  </div>

  <app-comunicados-inicio />

  <app-disponibilidad-hoy />
</main>
'@

Escribir 'src\app\components\admin\admin.html' @'
<section class="admin">
  <h1>Panel de administración</h1>
  <p>Sesión iniciada. Elige qué deseas gestionar.</p>
  <div class="opciones">
    <a class="link-button" routerLink="/admin/canchas">Administrar canchas →</a>
    <a class="link-button" routerLink="/admin/reservas">Administrar reservas →</a>
    <a class="link-button" routerLink="/admin/campeonatos">Administrar campeonatos →</a>
    <a class="link-button morado" routerLink="/admin/reportes">📊 Reportes →</a>
    <a class="link-button ambar" routerLink="/admin/comunicados">📣 Comunicados →</a>
    <a class="link-button verde" routerLink="/reservar">Registrar una reserva →</a>
  </div>
</section>
'@

Escribir 'src\app\components\admin\admin.css' @'
.admin {
  max-width: 900px;
  margin: 50px auto;
  padding: 0 20px;
  color: #1f2937;
}

.admin p {
  color: #64748b;
}

.link-button {
  display: inline-block;
  margin-top: 12px;
  padding: 12px 18px;
  color: white;
  background: #2563eb;
  border-radius: 8px;
  text-decoration: none;
  font-weight: 600;
}

.opciones {
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
}

.verde {
  background: #16a34a;
}

.morado {
  background: #7c3aed;
}

.ambar {
  background: #d97706;
}
'@

Escribir 'src\app\app.routes.ts' @'
import { Routes } from '@angular/router';
import { Home } from './components/home/home';
import { CanchasList } from './components/canchas-list/canchas-list';
import { Login } from './components/login/login';
import { Reservar } from './components/reservar/reservar';
import { CampeonatosList } from './components/campeonatos-list/campeonatos-list';
import { CampeonatoDetalle } from './components/campeonato-detalle/campeonato-detalle';
import { authGuard } from './guards/auth.guard';
import { adminGuard } from './guards/admin.guard';

/**
 * Las páginas públicas se cargan con la aplicación.
 * Las de administración y "Mis reservas" se cargan bajo demanda (loadComponent = lazy loading):
 * un visitante que solo mira las canchas no descarga el código del panel de administración.
 */
export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio | Gestión de Canchas' },
  { path: 'canchas', component: CanchasList, title: 'Listado de canchas' },
  { path: 'reservar', component: Reservar, title: 'Reservar cancha' },
  { path: 'campeonatos', component: CampeonatosList, title: 'Campeonatos' },
  { path: 'campeonatos/:id', component: CampeonatoDetalle, title: 'Campeonato' },
  { path: 'login', component: Login, title: 'Iniciar sesión' },
  {
    path: 'mis-reservas',
    canActivate: [authGuard],
    title: 'Mis reservas',
    loadComponent: () => import('./components/mis-reservas/mis-reservas').then((m) => m.MisReservas)
  },
  {
    path: 'admin',
    canActivate: [adminGuard],
    children: [
      {
        path: '', title: 'Administración',
        loadComponent: () => import('./components/admin/admin').then((m) => m.Admin)
      },
      {
        path: 'canchas', title: 'Administrar canchas',
        loadComponent: () => import('./components/admin-canchas/admin-canchas').then((m) => m.AdminCanchas)
      },
      {
        path: 'canchas/nueva', title: 'Nueva cancha',
        loadComponent: () => import('./components/cancha-form/cancha-form').then((m) => m.CanchaForm)
      },
      {
        path: 'canchas/:id/editar', title: 'Editar cancha',
        loadComponent: () => import('./components/cancha-form/cancha-form').then((m) => m.CanchaForm)
      },
      {
        path: 'reservas', title: 'Reservas',
        loadComponent: () => import('./components/admin-reservas/admin-reservas').then((m) => m.AdminReservas)
      },
      {
        path: 'campeonatos', title: 'Administrar campeonatos',
        loadComponent: () => import('./components/admin-campeonatos/admin-campeonatos').then((m) => m.AdminCampeonatos)
      },
      {
        path: 'campeonatos/nuevo', title: 'Nuevo campeonato',
        loadComponent: () => import('./components/campeonato-form/campeonato-form').then((m) => m.CampeonatoForm)
      },
      {
        path: 'campeonatos/:id/editar', title: 'Editar campeonato',
        loadComponent: () => import('./components/campeonato-form/campeonato-form').then((m) => m.CampeonatoForm)
      },
      {
        path: 'campeonatos/:id/gestion', title: 'Gestionar torneo',
        loadComponent: () => import('./components/admin-torneo/admin-torneo').then((m) => m.AdminTorneo)
      },
      {
        path: 'reportes', title: 'Reportes',
        loadComponent: () => import('./components/admin-reportes/admin-reportes').then((m) => m.AdminReportes)
      },
      {
        path: 'comunicados', title: 'Comunicados',
        loadComponent: () => import('./components/admin-comunicados/admin-comunicados').then((m) => m.AdminComunicados)
      }
    ]
  },
  { path: '**', redirectTo: '' }
];
'@

Write-Host "`nListo: 16 archivos escritos." -ForegroundColor Cyan
