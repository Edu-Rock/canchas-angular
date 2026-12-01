# Fase 2 frontend pendiente (PATCH de estados, version actual de los archivos): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase2-frontend-pendiente.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\package.json")) { Write-Host "No encuentro $base\package.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\app\components\admin-campeonatos\admin-campeonatos.css' @'
.page { max-width: 1100px; margin: 32px auto; padding: 0 20px; color: #1f2937; }
.page-header { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 16px; margin-bottom: 12px; }
.intro { color: #64748b; }
.primary-button { padding: 10px 16px; color: white; background: #2563eb; border-radius: 8px; text-decoration: none; font-weight: 600; }
.tabla { width: 100%; border-collapse: collapse; background: #fff; border: 1px solid #dbe3ee; }
.tabla th, .tabla td { padding: 12px 14px; text-align: left; border-bottom: 1px solid #e2e8f0; }
.tabla th { background: #f1f5f9; font-size: 13px; text-transform: uppercase; color: #475569; }
.acciones { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.acciones a, .acciones button { padding: 6px 12px; border-radius: 6px; font-size: 14px; font-weight: 600; text-decoration: none; cursor: pointer; }
.primary { color: white; background: #2563eb; border: none; }
.secondary { color: #1e3a8a; background: #e0e7ff; border: none; }
.danger { color: white; background: #dc2626; border: none; }
.danger-outline { color: #b91c1c; background: white; border: 1px solid #fca5a5; }
.pregunta { font-weight: 600; color: #b91c1c; }
.badge { font-size: 12px; font-weight: 700; padding: 4px 10px; border-radius: 999px; }
.estado-INSCRIPCIONES { background: #dbeafe; color: #1e40af; }
.estado-EN_CURSO { background: #dcfce7; color: #166534; }
.estado-FINALIZADO { background: #fef3c7; color: #92400e; }
.estado-CANCELADO { background: #e5e7eb; color: #374151; }
.vacio { text-align: center; color: #64748b; }
.message { color: #2563eb; font-weight: 600; }
.error { padding: 10px 14px; color: #991b1b; background: #fee2e2; border-radius: 8px; font-weight: 600; }
.success { padding: 10px 14px; color: #166534; background: #dcfce7; border-radius: 8px; font-weight: 600; }
.warning-outline { color: #92400e; background: white; border: 1px solid #fcd34d; }
'@

Escribir 'src\app\components\admin-campeonatos\admin-campeonatos.html' @'
<section class="page">
  <div class="page-header">
    <div>
      <h1>Administrar campeonatos</h1>
      <p class="intro">Crea torneos, inscribe equipos y registra resultados.</p>
    </div>
    <a class="primary-button" routerLink="/admin/campeonatos/nuevo">+ Nuevo campeonato</a>
  </div>

  @if (errorMessage()) { <p class="error">{{ errorMessage() }}</p> }

  @if (loading()) {
    <p class="message">Cargando campeonatos...</p>
  } @else {
    <table class="tabla">
      <thead>
        <tr><th>Nombre</th><th>Inicio</th><th>Estado</th><th>Campeón</th><th>Acciones</th></tr>
      </thead>
      <tbody>
        @for (c of campeonatos(); track c.id) {
          <tr>
            <td>{{ c.nombre }}</td>
            <td>{{ c.fechaInicio }}</td>
            <td><span class="badge" [class]="'estado-' + c.estado">{{ c.estado }}</span></td>
            <td>{{ c.campeon ?? '—' }}</td>
            <td class="acciones">
              @if (cancelandoId() === c.id) {
                <span class="pregunta">¿Cancelar el torneo? Ya no se podrán registrar resultados.</span>
                <button type="button" class="danger" (click)="cancelarTorneo(c)">Sí, cancelar</button>
                <button type="button" class="secondary" (click)="cancelandoId.set(null)">No</button>
              } @else if (confirmandoId() === c.id) {
                <span class="pregunta">¿Eliminar con todos sus equipos y partidos?</span>
                <button type="button" class="danger" [disabled]="eliminandoId() === c.id" (click)="eliminar(c)">Sí</button>
                <button type="button" class="secondary" (click)="confirmandoId.set(null)">No</button>
              } @else {
                <a class="primary" [routerLink]="['/admin/campeonatos', c.id, 'gestion']">Gestionar</a>
                <a class="secondary" [routerLink]="['/admin/campeonatos', c.id, 'editar']">Editar</a>
                @if (puedeCancelar(c)) {
                  <button type="button" class="warning-outline" (click)="cancelandoId.set(c.id)">Cancelar torneo</button>
                }
                <button type="button" class="danger-outline" (click)="pedirConfirmacion(c.id)">Eliminar</button>
              }
            </td>
          </tr>
        } @empty {
          <tr><td colspan="5" class="vacio">No hay campeonatos. Crea el primero con "+ Nuevo campeonato".</td></tr>
        }
      </tbody>
    </table>
  }
</section>
'@

Escribir 'src\app\components\admin-campeonatos\admin-campeonatos.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminCampeonatos } from './admin-campeonatos';
import { Campeonato } from '../../models/campeonato';
import { ToastService } from '../../services/toast.service';

describe('AdminCampeonatos', () => {
  let fixture: ComponentFixture<AdminCampeonatos>;
  let component: AdminCampeonatos;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/campeonatos';
  const base: Campeonato = { id: 3, nombre: 'Copa', fechaInicio: '2026-12-10', fechaFin: null, premio: null,
    estado: 'EN_CURSO', campeon: null };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminCampeonatos],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminCampeonatos);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === url).flush({
      contenido: [base, { ...base, id: 4, nombre: 'Copa Vieja', estado: 'FINALIZADO', campeon: 'Halcones' }],
      pagina: 0, tamanio: 100, totalElementos: 2, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('solo ofrece cancelar torneos en inscripciones o en curso', () => {
    expect(component.puedeCancelar(component.campeonatos()[0])).toBe(true);
    expect(component.puedeCancelar(component.campeonatos()[1])).toBe(false);
  });

  it('cancelar torneo hace PATCH y actualiza la fila', () => {
    component.cancelarTorneo(base);
    const req = httpMock.expectOne(`${url}/3/estado`);
    expect(req.request.method).toBe('PATCH');
    req.flush({ ...base, estado: 'CANCELADO' });

    expect(component.campeonatos()[0].estado).toBe('CANCELADO');
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Campeonato cancelado');
  });
});
'@

Escribir 'src\app\components\admin-campeonatos\admin-campeonatos.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CampeonatoService } from '../../services/campeonato.service';
import { Campeonato } from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Administración de campeonatos: listar, crear, editar, gestionar y eliminar. */
@Component({
  selector: 'app-admin-campeonatos',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin-campeonatos.html',
  styleUrl: './admin-campeonatos.css'
})
export class AdminCampeonatos implements OnInit {
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly toast = inject(ToastService);

  readonly campeonatos = signal<Campeonato[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly confirmandoId = signal<number | null>(null);
  readonly eliminandoId = signal<number | null>(null);
  /** id del campeonato que pide confirmación para cancelarse. */
  readonly cancelandoId = signal<number | null>(null);

  ngOnInit(): void {
    this.campeonatoService.listar().subscribe({
      next: (pagina) => {
        this.campeonatos.set(pagina.contenido);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar los campeonatos.'));
        this.loading.set(false);
      }
    });
  }

  /** Solo se puede cancelar un torneo en INSCRIPCIONES o EN_CURSO. */
  puedeCancelar(c: Campeonato): boolean {
    return c.estado === 'INSCRIPCIONES' || c.estado === 'EN_CURSO';
  }

  /** PATCH: estado → CANCELADO (los datos del torneo se conservan). */
  cancelarTorneo(c: Campeonato): void {
    this.campeonatoService.cancelar(c.id).subscribe({
      next: (actualizado) => {
        this.campeonatos.update((lista) => lista.map((x) => (x.id === actualizado.id ? actualizado : x)));
        this.toast.exito('Campeonato cancelado', `${c.nombre}: sus equipos y partidos se conservan.`);
        this.cancelandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo cancelar el campeonato', mensajeDeError(err, 'Intenta nuevamente.'));
        this.cancelandoId.set(null);
      }
    });
  }

  pedirConfirmacion(id: number): void {
    this.confirmandoId.set(id);
  }

  eliminar(c: Campeonato): void {
    this.eliminandoId.set(c.id);
    this.campeonatoService.eliminar(c.id).subscribe({
      next: () => {
        this.campeonatos.update((lista) => lista.filter((x) => x.id !== c.id));
        this.toast.exito('Campeonato eliminado', c.nombre);
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo eliminar el campeonato', mensajeDeError(err, 'Intenta nuevamente.'));
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      }
    });
  }
}
'@

Escribir 'src\app\components\admin-canchas\admin-canchas.css' @'
.page {
  max-width: 1100px;
  margin: 32px auto;
  padding: 0 20px;
  color: #1f2937;
}

.page-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 16px;
  margin-bottom: 12px;
}

.intro {
  color: #64748b;
}

.primary-button {
  padding: 10px 16px;
  color: white;
  background: #2563eb;
  border-radius: 8px;
  text-decoration: none;
  font-weight: 600;
}

.primary-button:hover {
  background: #1d4ed8;
}

.tabla {
  width: 100%;
  border-collapse: collapse;
  background: #fff;
  border: 1px solid #dbe3ee;
  border-radius: 10px;
  overflow: hidden;
}

.tabla th,
.tabla td {
  padding: 12px 14px;
  text-align: left;
  border-bottom: 1px solid #e2e8f0;
}

.tabla th {
  background: #f1f5f9;
  font-size: 13px;
  text-transform: uppercase;
  color: #475569;
}

.acciones-col {
  width: 260px;
}

.acciones {
  display: flex;
  gap: 8px;
  align-items: center;
  flex-wrap: wrap;
}

.acciones a,
.acciones button {
  padding: 6px 12px;
  border-radius: 6px;
  font-size: 14px;
  font-weight: 600;
  text-decoration: none;
  cursor: pointer;
}

.secondary {
  color: #1e3a8a;
  background: #e0e7ff;
  border: none;
}

.danger {
  color: white;
  background: #dc2626;
  border: none;
}

.danger:disabled {
  background: #fca5a5;
}

.danger-outline {
  color: #b91c1c;
  background: white;
  border: 1px solid #fca5a5;
}

.pregunta {
  font-weight: 600;
  color: #b91c1c;
}

.badge {
  font-size: 12px;
  font-weight: 700;
  padding: 4px 10px;
  border-radius: 999px;
}

.estado-DISPONIBLE {
  background: #dcfce7;
  color: #166534;
}

.estado-MANTENIMIENTO {
  background: #fef9c3;
  color: #854d0e;
}

.estado-INACTIVA {
  background: #e5e7eb;
  color: #374151;
}

.vacio {
  text-align: center;
  color: #64748b;
}

.message {
  color: #2563eb;
  font-weight: 600;
}

.error {
  padding: 10px 14px;
  color: #991b1b;
  background: #fee2e2;
  border-radius: 8px;
  font-weight: 600;
}

.success {
  padding: 10px 14px;
  color: #166534;
  background: #dcfce7;
  border-radius: 8px;
  font-weight: 600;
}

.estados {
  display: flex;
  gap: 4px;
  flex-wrap: wrap;
}

.chip {
  padding: 4px 10px;
  border: 1px solid #cbd5e1;
  border-radius: 999px;
  background: white;
  color: #64748b;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
}

.chip:hover:not(.activo):not(:disabled) {
  border-color: #2563eb;
  color: #1e3a8a;
}

.chip.activo {
  border-color: transparent;
  cursor: default;
}

.chip:disabled {
  opacity: 0.6;
}
'@

Escribir 'src\app\components\admin-canchas\admin-canchas.html' @'
<section class="page">
  <div class="page-header">
    <div>
      <h1>Administrar canchas</h1>
      <p class="intro">Crear, editar y eliminar canchas del recinto.</p>
    </div>
    <a class="primary-button" routerLink="/admin/canchas/nueva">+ Nueva cancha</a>
  </div>

  @if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  }

  @if (loading()) {
    <p class="message">Cargando canchas...</p>
  } @else {
    <table class="tabla">
      <thead>
        <tr>
          <th>#</th>
          <th>Nombre</th>
          <th>Tipo de grass</th>
          <th>Precio/hora</th>
          <th>Estado</th>
          <th class="acciones-col">Acciones</th>
        </tr>
      </thead>
      <tbody>
        @for (cancha of canchas(); track cancha.id) {
          <tr>
            <td>{{ cancha.id }}</td>
            <td>{{ cancha.nombre }}</td>
            <td>{{ cancha.tipoGrass }}</td>
            <td>S/ {{ cancha.precioHora }}</td>
            <td>
              <div class="estados" role="group" [attr.aria-label]="'Estado de ' + cancha.nombre">
                @for (e of estados; track e) {
                  <button type="button" class="chip" [class]="'chip ' + (cancha.estado === e ? 'activo estado-' + e : '')"
                          [attr.aria-pressed]="cancha.estado === e" [disabled]="cambiandoId() === cancha.id"
                          (click)="cambiarEstado(cancha, e)">{{ nombreEstado[e] }}</button>
                }
              </div>
            </td>
            <td class="acciones">
              @if (confirmandoId() === cancha.id) {
                <span class="pregunta">¿Eliminar?</span>
                <button type="button" class="danger" [disabled]="eliminandoId() === cancha.id"
                        (click)="eliminar(cancha)">
                  {{ eliminandoId() === cancha.id ? 'Eliminando...' : 'Sí, eliminar' }}
                </button>
                <button type="button" class="secondary" (click)="cancelarEliminar()">No</button>
              } @else {
                <a class="secondary" [routerLink]="['/admin/canchas', cancha.id, 'editar']">Editar</a>
                <button type="button" class="danger-outline" (click)="pedirConfirmacion(cancha.id)">Eliminar</button>
              }
            </td>
          </tr>
        } @empty {
          <tr>
            <td colspan="6" class="vacio">No hay canchas registradas. Crea la primera con "+ Nueva cancha".</td>
          </tr>
        }
      </tbody>
    </table>
  }
</section>
'@

Escribir 'src\app\components\admin-canchas\admin-canchas.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminCanchas } from './admin-canchas';
import { Cancha } from '../../models/cancha';
import { ToastService } from '../../services/toast.service';

describe('AdminCanchas', () => {
  let fixture: ComponentFixture<AdminCanchas>;
  let component: AdminCanchas;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas';
  const canchas: Cancha[] = [
    { id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' },
    { id: 2, nombre: 'Cancha Sur', tipoGrass: 'Natural', precioHora: 100, estado: 'MANTENIMIENTO' }
  ];

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminCanchas],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(AdminCanchas);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((req) => req.url === url).flush({
      contenido: canchas, pagina: 0, tamanio: 100, totalElementos: 2, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('muestra una fila por cancha', () => {
    const filas = (fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr');
    expect(filas.length).toBe(2);
  });

  it('eliminar pide confirmación y luego hace DELETE', async () => {
    component.pedirConfirmacion(1);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('¿Eliminar?');

    component.eliminar(canchas[0]);
    const req = httpMock.expectOne(`${url}/1`);
    expect(req.request.method).toBe('DELETE');
    req.flush(null, { status: 204, statusText: 'No Content' });
    await fixture.whenStable();

    expect(component.canchas().length).toBe(1);
    expect(TestBed.inject(ToastService).toasts()).toEqual([
      expect.objectContaining({ tipo: 'exito', titulo: 'Cancha eliminada', detalle: 'Cancha Norte' })
    ]);
  });

  it('si el backend responde 409 muestra su mensaje y no borra la fila', async () => {
    component.pedirConfirmacion(1);
    component.eliminar(canchas[0]);
    httpMock.expectOne(`${url}/1`).flush(
      { status: 409, mensaje: 'No se puede eliminar la cancha porque tiene reservas asociadas' },
      { status: 409, statusText: 'Conflict' }
    );
    await fixture.whenStable();

    expect(component.canchas().length).toBe(2);
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.tipo).toBe('error');
    expect(toast.detalle).toContain('tiene reservas asociadas');
  });

  it('cambiar estado hace PATCH y avisa si hay reservas futuras afectadas', () => {
    component.cambiarEstado(canchas[0], 'MANTENIMIENTO');
    const req = httpMock.expectOne(`${url}/1/estado`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ estado: 'MANTENIMIENTO' });
    req.flush({ cancha: { ...canchas[0], estado: 'MANTENIMIENTO' }, reservasFuturasAfectadas: 3 });

    expect(component.canchas()[0].estado).toBe('MANTENIMIENTO');
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.tipo).toBe('advertencia');
    expect(toast.detalle).toContain('3 reserva(s) futura(s)');
  });

  it('no hace nada si se elige el estado que ya tiene', () => {
    component.cambiarEstado(canchas[0], 'DISPONIBLE');
    httpMock.expectNone(`${url}/1/estado`);
  });
});
'@

Escribir 'src\app\components\admin-canchas\admin-canchas.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { Cancha, ESTADOS_CANCHA, EstadoCancha } from '../../models/cancha';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Tabla de administración de canchas: listar, ir a crear/editar y eliminar con confirmación. */
@Component({
  selector: 'app-admin-canchas',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin-canchas.html',
  styleUrl: './admin-canchas.css'
})
export class AdminCanchas implements OnInit {
  private readonly canchaService = inject(CanchaService);
  private readonly toast = inject(ToastService);

  readonly canchas = signal<Cancha[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');

  /** id de la cancha que está pidiendo confirmación para eliminar (null = ninguna). */
  readonly confirmandoId = signal<number | null>(null);
  readonly eliminandoId = signal<number | null>(null);
  /** id de la cancha cuyo estado se está cambiando (desactiva sus botones). */
  readonly cambiandoId = signal<number | null>(null);
  readonly estados = ESTADOS_CANCHA;
  readonly nombreEstado: Record<EstadoCancha, string> = {
    DISPONIBLE: 'Disponible',
    MANTENIMIENTO: 'Mantenim.',
    INACTIVA: 'Inactiva'
  };

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.loading.set(true);
    this.canchaService.getCanchas().subscribe({
      next: (data) => {
        this.canchas.set(data);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar las canchas.'));
        this.loading.set(false);
      }
    });
  }

  /** PATCH: cambia solo el estado con un clic. Avisa si quedan reservas futuras afectadas. */
  cambiarEstado(cancha: Cancha, estado: EstadoCancha): void {
    if (cancha.estado === estado || this.cambiandoId() !== null) {
      return;
    }
    this.cambiandoId.set(cancha.id);
    this.canchaService.cambiarEstado(cancha.id, estado).subscribe({
      next: (r) => {
        this.canchas.update((lista) => lista.map((c) => (c.id === r.cancha.id ? r.cancha : c)));
        this.cambiandoId.set(null);
        if (r.reservasFuturasAfectadas > 0) {
          this.toast.advertencia(`${r.cancha.nombre}: ${r.cancha.estado}`,
            `Tiene ${r.reservasFuturasAfectadas} reserva(s) futura(s). Revísalas en Administrar reservas.`);
        } else {
          this.toast.exito(`${r.cancha.nombre}: ${r.cancha.estado}`);
        }
      },
      error: (err: HttpErrorResponse) => {
        this.cambiandoId.set(null);
        this.toast.error('No se pudo cambiar el estado', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  pedirConfirmacion(id: number): void {
    this.confirmandoId.set(id);
  }

  cancelarEliminar(): void {
    this.confirmandoId.set(null);
  }

  eliminar(cancha: Cancha): void {
    this.eliminandoId.set(cancha.id);
    this.canchaService.eliminar(cancha.id).subscribe({
      next: () => {
        this.canchas.update((lista) => lista.filter((c) => c.id !== cancha.id));
        this.toast.exito('Cancha eliminada', cancha.nombre);
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        // 409 → tiene reservas asociadas (mensaje viene del backend)
        this.toast.error('No se pudo eliminar la cancha', mensajeDeError(err, 'Intenta nuevamente.'));
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      }
    });
  }
}
'@

Escribir 'src\app\components\admin-reservas\admin-reservas.css' @'
.page {
  max-width: 1200px;
  margin: 32px auto;
  padding: 0 20px;
  color: #1f2937;
}

.page-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 16px;
  margin-bottom: 12px;
}

.intro {
  color: #64748b;
}

.primary-button {
  padding: 10px 16px;
  color: white;
  background: #16a34a;
  border-radius: 8px;
  text-decoration: none;
  font-weight: 600;
}

.tabla-wrap {
  overflow-x: auto;
}

.tabla {
  width: 100%;
  border-collapse: collapse;
  background: #fff;
  border: 1px solid #dbe3ee;
}

.tabla th,
.tabla td {
  padding: 10px 12px;
  text-align: left;
  border-bottom: 1px solid #e2e8f0;
  white-space: nowrap;
}

.tabla th {
  background: #f1f5f9;
  font-size: 13px;
  text-transform: uppercase;
  color: #475569;
}

tr.cancelada td {
  color: #94a3b8;
}

.acciones {
  display: flex;
  gap: 8px;
  align-items: center;
}

.acciones button {
  padding: 6px 12px;
  border-radius: 6px;
  font-size: 14px;
  font-weight: 600;
  cursor: pointer;
}

.secondary {
  color: #1e3a8a;
  background: #e0e7ff;
  border: none;
}

.danger {
  color: white;
  background: #dc2626;
  border: none;
}

.danger-outline {
  color: #b91c1c;
  background: white;
  border: 1px solid #fca5a5;
}

.pregunta {
  font-weight: 600;
  color: #b91c1c;
}

.badge {
  font-size: 12px;
  font-weight: 700;
  padding: 4px 10px;
  border-radius: 999px;
}

.estado-CONFIRMADA {
  background: #dcfce7;
  color: #166534;
}

.estado-PENDIENTE {
  background: #fef9c3;
  color: #854d0e;
}

.estado-CANCELADA {
  background: #e5e7eb;
  color: #6b7280;
}

.vacio {
  text-align: center;
  color: #64748b;
}

.message {
  color: #2563eb;
  font-weight: 600;
}

.error {
  padding: 10px 14px;
  color: #991b1b;
  background: #fee2e2;
  border-radius: 8px;
  font-weight: 600;
}

.success {
  padding: 10px 14px;
  color: #166534;
  background: #dcfce7;
  border-radius: 8px;
  font-weight: 600;
}

.success-outline {
  color: #166534;
  background: white;
  border: 1px solid #86efac;
}
'@

Escribir 'src\app\components\admin-reservas\admin-reservas.html' @'
<section class="page">
  <div class="page-header">
    <div>
      <h1>Reservas</h1>
      <p class="intro">Todas las reservas registradas, de la más reciente a la más antigua.</p>
    </div>
    <a class="primary-button" routerLink="/reservar">+ Nueva reserva</a>
  </div>
  @if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  }

  @if (loading()) {
    <p class="message">Cargando reservas...</p>
  } @else {
    <div class="tabla-wrap">
      <table class="tabla">
        <thead>
          <tr>
            <th>#</th>
            <th>Fecha</th>
            <th>Horario</th>
            <th>Cancha</th>
            <th>Cliente</th>
            <th>Teléfono</th>
            <th>Total</th>
            <th>Estado</th>
            <th>Acciones</th>
          </tr>
        </thead>
        <tbody>
          @for (r of reservas(); track r.id) {
            <tr [class.cancelada]="r.estadoReserva === 'CANCELADA'">
              <td>{{ r.id }}</td>
              <td>{{ r.fechaReserva }}</td>
              <td>{{ hhmm(r.horaInicio) }}–{{ hhmm(r.horaFin) }}</td>
              <td>{{ r.canchaNombre }}</td>
              <td>{{ r.clienteNombre }}</td>
              <td>{{ r.clienteTelefono || '—' }}</td>
              <td>S/ {{ r.totalPago }}</td>
              <td><span class="badge" [class]="'estado-' + r.estadoReserva">{{ r.estadoReserva }}</span></td>
              <td class="acciones">
                @if (confirmandoId() === r.id) {
                  <span class="pregunta">¿Eliminar?</span>
                  <button type="button" class="danger" [disabled]="procesandoId() === r.id" (click)="eliminar(r)">Sí</button>
                  <button type="button" class="secondary" (click)="cancelarEliminar()">No</button>
                } @else {
                  @if (r.estadoReserva !== 'CANCELADA') {
                    <button type="button" class="secondary" [disabled]="procesandoId() === r.id"
                            (click)="cancelar(r)">Cancelar</button>
                  } @else {
                    <button type="button" class="success-outline" [disabled]="procesandoId() === r.id"
                            (click)="reactivar(r)">Reactivar</button>
                  }
                  <button type="button" class="danger-outline" (click)="pedirConfirmacion(r.id)">Eliminar</button>
                }
              </td>
            </tr>
          } @empty {
            <tr>
              <td colspan="9" class="vacio">No hay reservas registradas.</td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  }
</section>
'@

Escribir 'src\app\components\admin-reservas\admin-reservas.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminReservas } from './admin-reservas';
import { Reserva } from '../../models/reserva';
import { ToastService } from '../../services/toast.service';

describe('AdminReservas', () => {
  let fixture: ComponentFixture<AdminReservas>;
  let component: AdminReservas;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reservas';
  const reserva: Reserva = {
    id: 4, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana', clienteTelefono: null,
    fechaReserva: '2099-01-01', horaInicio: '18:00:00', horaFin: '20:00:00', totalPago: 160, estadoReserva: 'CONFIRMADA'
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminReservas],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminReservas);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === url).flush({
      contenido: [reserva], pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('muestra la reserva con su horario', () => {
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('18:00–20:00');
  });

  it('cancelar hace PATCH solo con el estado', () => {
    component.cancelar(reserva);
    const req = httpMock.expectOne(`${url}/4/estado`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ estado: 'CANCELADA' });
    req.flush({ ...reserva, estadoReserva: 'CANCELADA' });
    expect(component.reservas()[0].estadoReserva).toBe('CANCELADA');
  });

  it('reactivar con el horario ya ocupado muestra el 409 en un toast', () => {
    component.reservas.set([{ ...reserva, estadoReserva: 'CANCELADA' }]);
    component.reactivar(component.reservas()[0]);
    const req = httpMock.expectOne(`${url}/4/estado`);
    expect(req.request.body).toEqual({ estado: 'CONFIRMADA' });
    req.flush({ status: 409, mensaje: 'No se puede reactivar: el horario seleccionado ya se encuentra reservado' },
      { status: 409, statusText: 'Conflict' });

    expect(component.reservas()[0].estadoReserva).toBe('CANCELADA');
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.titulo).toBe('No se pudo reactivar la reserva');
    expect(toast.detalle).toContain('No se puede reactivar');
  });

  it('eliminar hace DELETE y quita la fila', () => {
    component.pedirConfirmacion(4);
    component.eliminar(reserva);
    httpMock.expectOne(`${url}/4`).flush(null, { status: 204, statusText: 'No Content' });
    expect(component.reservas().length).toBe(0);
  });
});
'@

Escribir 'src\app\components\admin-reservas\admin-reservas.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { ReservaService } from '../../services/reserva.service';
import { EstadoReserva, Reserva, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Listado de reservas (requiere JWT): cancelar o reactivar (PATCH de estado) y eliminar con confirmación. */
@Component({
  selector: 'app-admin-reservas',
  standalone: true,
  imports: [RouterLink],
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
'@

Escribir 'src\app\models\cancha.ts' @'
/**
 * Valores válidos de estado. Deben coincidir con el enum EstadoCancha.java del backend.
 */
export type EstadoCancha = 'DISPONIBLE' | 'MANTENIMIENTO' | 'INACTIVA';

/** Lista para llenar <select> en los formularios. */
export const ESTADOS_CANCHA: readonly EstadoCancha[] = ['DISPONIBLE', 'MANTENIMIENTO', 'INACTIVA'];

/** Modalidades de juego (Modalidad.java). */
export type Modalidad = 'FUTBOL_5' | 'FUTBOL_6' | 'FUTBOL_7' | 'FUTBOL_8' | 'FUTBOL_9' | 'FUTBOL_11';

/** Para el <select> del formulario: etiqueta y jugadores por defecto (los dos equipos). */
export const MODALIDADES: readonly { valor: Modalidad; etiqueta: string; jugadores: number }[] = [
  { valor: 'FUTBOL_5', etiqueta: 'Fútbol 5', jugadores: 10 },
  { valor: 'FUTBOL_6', etiqueta: 'Fútbol 6', jugadores: 12 },
  { valor: 'FUTBOL_7', etiqueta: 'Fútbol 7', jugadores: 14 },
  { valor: 'FUTBOL_8', etiqueta: 'Fútbol 8', jugadores: 16 },
  { valor: 'FUTBOL_9', etiqueta: 'Fútbol 9', jugadores: 18 },
  { valor: 'FUTBOL_11', etiqueta: 'Fútbol 11', jugadores: 22 }
];

/** "FUTBOL_7" → "Fútbol 7" */
export function nombreModalidad(m: string | null | undefined): string {
  return MODALIDADES.find((x) => x.valor === m)?.etiqueta ?? '';
}

/** Lo que devuelve el backend (GET). Tiene la misma forma que CanchaResponse.java. */
export interface Cancha {
  id: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
  /** Detalles opcionales (fase 3). */
  imagenUrl?: string | null;
  modalidad?: Modalidad | null;
  capacidadJugadores?: number | null;
}

/** Lo que se envía al backend en POST y PUT (sin id: lo genera la base de datos). */
export type CanchaRequest = Omit<Cancha, 'id'>;

/** Respuesta de PATCH /api/canchas/{id}/estado (CambioEstadoCanchaResponse.java). */
export interface CambioEstadoCancha {
  cancha: Cancha;
  /** Reservas activas desde hoy en una cancha que ya no está DISPONIBLE (0 si vuelve a DISPONIBLE). */
  reservasFuturasAfectadas: number;
}

/** GET /api/canchas/disponibilidad?fecha= (DisponibilidadDiaResponse.java). Público. */
export interface DisponibilidadDia {
  idCancha: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
  imagenUrl: string | null;
  modalidad: Modalidad | null;
  capacidadJugadores: number | null;
  fecha: string;
  horasTotales: number;
  horasReservadas: number;
  /** Bloques de 1 hora que aún se pueden reservar (si es hoy, sin contar los que ya pasaron). */
  horasLibres: number;
  /** "HH:mm" o "HH:mm:ss"; null si no queda ninguno. */
  proximoLibre: string | null;
}
'@

Escribir 'src\app\services\campeonato.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CampeonatoService } from './campeonato.service';

describe('CampeonatoService', () => {
  let service: CampeonatoService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(CampeonatoService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('usa las rutas del backend para fixture, llaves y resultado', () => {
    service.generarFixture(3).subscribe();
    expect(httpMock.expectOne(`${API}/campeonatos/3/fixture`).request.method).toBe('POST');

    service.generarLlaves(3).subscribe();
    expect(httpMock.expectOne(`${API}/campeonatos/3/llaves`).request.method).toBe('POST');

    service.registrarResultado(7, { golesLocal: 1, golesVisitante: 0, penalesLocal: null, penalesVisitante: null, goles: [] }).subscribe();
    const req = httpMock.expectOne(`${API}/partidos/7/resultado`);
    expect(req.request.method).toBe('PUT');
    expect(req.request.body.golesLocal).toBe(1);

  });

  it('inscribe equipos en el campeonato y los retira por /api/equipos', () => {
    service.inscribirEquipo(3, { nombre: 'Halcones', delegado: null, telefono: null, jugadores: [] }).subscribe();
    expect(httpMock.expectOne(`${API}/campeonatos/3/equipos`).request.method).toBe('POST');
    service.eliminarEquipo(9).subscribe();
    expect(httpMock.expectOne(`${API}/equipos/9`).request.method).toBe('DELETE');
  });

  it('cancelar hace PATCH con estado CANCELADO', () => {
    service.cancelar(3).subscribe();
    const req = httpMock.expectOne(`${API}/campeonatos/3/estado`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ estado: 'CANCELADO' });
    req.flush({});
  });
});
'@

Escribir 'src\app\services\campeonato.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { PageResponse } from '../models/page-response';
import {
  Campeonato,
  CampeonatoRequest,
  Equipo,
  EquipoRequest,
  Goleador,
  JugadorRequest,
  Partido,
  PosicionesGrupo,
  ResultadoRequest
} from '../models/campeonato';

/**
 * Campeonatos y torneo. Los GET son públicos; POST/PUT/DELETE requieren JWT
 * (el interceptor agrega el token).
 */
@Injectable({
  providedIn: 'root'
})
export class CampeonatoService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/campeonatos`;

  // ---------- Campeonatos ----------

  /** GET /api/campeonatos (los más recientes primero). */
  listar(page = 0, size = 100): Observable<PageResponse<Campeonato>> {
    const params = new HttpParams().set('page', page).set('size', size).set('sort', 'fechaInicio,desc');
    return this.http.get<PageResponse<Campeonato>>(this.apiUrl, { params });
  }

  obtener(id: number): Observable<Campeonato> {
    return this.http.get<Campeonato>(`${this.apiUrl}/${id}`);
  }

  crear(campeonato: CampeonatoRequest): Observable<Campeonato> {
    return this.http.post<Campeonato>(this.apiUrl, campeonato);
  }

  actualizar(id: number, campeonato: CampeonatoRequest): Observable<Campeonato> {
    return this.http.put<Campeonato>(`${this.apiUrl}/${id}`, campeonato);
  }

  /** PATCH /api/campeonatos/{id}/estado: el único cambio manual permitido es CANCELADO. */
  cancelar(id: number): Observable<Campeonato> {
    return this.http.patch<Campeonato>(`${this.apiUrl}/${id}/estado`, { estado: 'CANCELADO' });
  }

  /** Borra también equipos, jugadores, partidos y goles. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }

  // ---------- Equipos ----------

  equipos(idCampeonato: number): Observable<Equipo[]> {
    return this.http.get<Equipo[]>(`${this.apiUrl}/${idCampeonato}/equipos`);
  }

  inscribirEquipo(idCampeonato: number, equipo: EquipoRequest): Observable<Equipo> {
    return this.http.post<Equipo>(`${this.apiUrl}/${idCampeonato}/equipos`, equipo);
  }

  actualizarEquipo(idEquipo: number, equipo: EquipoRequest): Observable<Equipo> {
    return this.http.put<Equipo>(`${API_URL}/equipos/${idEquipo}`, equipo);
  }

  eliminarEquipo(idEquipo: number): Observable<void> {
    return this.http.delete<void>(`${API_URL}/equipos/${idEquipo}`);
  }

  agregarJugador(idEquipo: number, jugador: JugadorRequest): Observable<Equipo> {
    return this.http.post<Equipo>(`${API_URL}/equipos/${idEquipo}/jugadores`, jugador);
  }

  // ---------- Fixture, llaves y resultados ----------

  /** Sortea grupos y crea los partidos. 409 si la cantidad de equipos no es 8/10/12/14/16. */
  generarFixture(idCampeonato: number): Observable<Partido[]> {
    return this.http.post<Partido[]>(`${this.apiUrl}/${idCampeonato}/fixture`, null);
  }

  /** Crea cuartos o semifinal con los 2 primeros de cada grupo. 409 si faltan partidos. */
  generarLlaves(idCampeonato: number): Observable<Partido[]> {
    return this.http.post<Partido[]>(`${this.apiUrl}/${idCampeonato}/llaves`, null);
  }

  partidos(idCampeonato: number): Observable<Partido[]> {
    return this.http.get<Partido[]>(`${this.apiUrl}/${idCampeonato}/partidos`);
  }

  registrarResultado(idPartido: number, resultado: ResultadoRequest): Observable<Partido> {
    return this.http.put<Partido>(`${API_URL}/partidos/${idPartido}/resultado`, resultado);
  }

  // ---------- Tablas ----------

  posiciones(idCampeonato: number): Observable<PosicionesGrupo[]> {
    return this.http.get<PosicionesGrupo[]>(`${this.apiUrl}/${idCampeonato}/posiciones`);
  }

  goleadores(idCampeonato: number): Observable<Goleador[]> {
    return this.http.get<Goleador[]>(`${this.apiUrl}/${idCampeonato}/goleadores`);
  }
}
'@

Escribir 'src\app\services\cancha.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { CambioEstadoCancha, Cancha, CanchaRequest, DisponibilidadDia, EstadoCancha } from '../models/cancha';
import { PageResponse } from '../models/page-response';
import { API_URL } from '../api.config';

@Injectable({
  providedIn: 'root'
})
export class CanchaService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/canchas`;

  /**
   * GET /api/canchas?page=0&size=20 → página completa (contenido + datos de paginación). Público.
   * Spring usa page (empieza en 0) y size (máximo 100).
   */
  listar(page = 0, size = 20): Observable<PageResponse<Cancha>> {
    const params = new HttpParams().set('page', page).set('size', size);
    return this.http.get<PageResponse<Cancha>>(this.apiUrl, { params });
  }

  /** Atajo para el listado actual: devuelve solo el arreglo de canchas. */
  getCanchas(): Observable<Cancha[]> {
    return this.listar(0, 100).pipe(map((respuesta) => respuesta.contenido));
  }

  /** GET /api/canchas/disponibilidad?fecha=yyyy-MM-dd → resumen del día de todas las canchas. Público. */
  disponibilidadDia(fecha: string): Observable<DisponibilidadDia[]> {
    return this.http.get<DisponibilidadDia[]>(`${this.apiUrl}/disponibilidad`, { params: new HttpParams().set('fecha', fecha) });
  }

  /** GET /api/canchas/{id}. Público. */
  obtener(id: number): Observable<Cancha> {
    return this.http.get<Cancha>(`${this.apiUrl}/${id}`);
  }

  /** POST /api/canchas → 201 con la cancha creada. Requiere JWT. */
  crear(cancha: CanchaRequest): Observable<Cancha> {
    return this.http.post<Cancha>(this.apiUrl, cancha);
  }

  /** PUT /api/canchas/{id} → 200 con la cancha actualizada. Requiere JWT. */
  actualizar(id: number, cancha: CanchaRequest): Observable<Cancha> {
    return this.http.put<Cancha>(`${this.apiUrl}/${id}`, cancha);
  }

  /** PATCH /api/canchas/{id}/estado → cambia solo el estado. Requiere JWT. */
  cambiarEstado(id: number, estado: EstadoCancha): Observable<CambioEstadoCancha> {
    return this.http.patch<CambioEstadoCancha>(`${this.apiUrl}/${id}/estado`, { estado });
  }

  /** DELETE /api/canchas/{id} → 204. Requiere JWT. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}
'@

Escribir 'src\app\services\reserva.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { PageResponse } from '../models/page-response';
import { Disponibilidad, EstadoReserva, Reserva, ReservaRequest } from '../models/reserva';

@Injectable({
  providedIn: 'root'
})
export class ReservaService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/reservas`;

  /** GET /api/reservas/disponibilidad?idCancha=&fecha= → horarios ocupados y libres. Público. */
  disponibilidad(idCancha: number, fecha: string): Observable<Disponibilidad> {
    const params = new HttpParams().set('idCancha', idCancha).set('fecha', fecha);
    return this.http.get<Disponibilidad>(`${this.apiUrl}/disponibilidad`, { params });
  }

  /** GET /api/reservas (más recientes primero). Requiere JWT: tiene datos de clientes. */
  listar(page = 0, size = 100): Observable<PageResponse<Reserva>> {
    const params = new HttpParams()
      .set('page', page)
      .set('size', size)
      .append('sort', 'fechaReserva,desc')
      .append('sort', 'horaInicio,desc');
    return this.http.get<PageResponse<Reserva>>(this.apiUrl, { params });
  }

  /** POST /api/reservas → 201. 409 si el horario ya está ocupado. Requiere JWT. */
  crear(reserva: ReservaRequest): Observable<Reserva> {
    return this.http.post<Reserva>(this.apiUrl, reserva);
  }

  /** PUT /api/reservas/{id}. Requiere JWT. */
  actualizar(id: number, reserva: ReservaRequest): Observable<Reserva> {
    return this.http.put<Reserva>(`${this.apiUrl}/${id}`, reserva);
  }

  /** PATCH /api/reservas/{id}/estado → cancelar o reactivar (reactivar puede dar 409). Requiere JWT. */
  cambiarEstado(id: number, estado: EstadoReserva): Observable<Reserva> {
    return this.http.patch<Reserva>(`${this.apiUrl}/${id}/estado`, { estado });
  }

  /** DELETE /api/reservas/{id} → 204. Requiere JWT. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}
'@

Write-Host "`nListo: 17 archivos escritos." -ForegroundColor Cyan
