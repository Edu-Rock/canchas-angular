# Fase 4 frontend (reportes): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase4-frontend.ps1
$base = 'C:\Angular\canchas-angular\src\app'
if (-not (Test-Path "$base\app.ts")) { Write-Host "No encuentro $base\app.ts" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'app.routes.ts' @'
import { Routes } from '@angular/router';
import { Home } from './components/home/home';
import { CanchasList } from './components/canchas-list/canchas-list';
import { Login } from './components/login/login';
import { Admin } from './components/admin/admin';
import { AdminCanchas } from './components/admin-canchas/admin-canchas';
import { CanchaForm } from './components/cancha-form/cancha-form';
import { Reservar } from './components/reservar/reservar';
import { AdminReservas } from './components/admin-reservas/admin-reservas';
import { CampeonatosList } from './components/campeonatos-list/campeonatos-list';
import { CampeonatoDetalle } from './components/campeonato-detalle/campeonato-detalle';
import { AdminCampeonatos } from './components/admin-campeonatos/admin-campeonatos';
import { CampeonatoForm } from './components/campeonato-form/campeonato-form';
import { AdminTorneo } from './components/admin-torneo/admin-torneo';
import { AdminReportes } from './components/admin-reportes/admin-reportes';
import { authGuard } from './guards/auth.guard';

export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio | Gestión de Canchas' },
  { path: 'canchas', component: CanchasList, title: 'Listado de canchas' },
  { path: 'reservar', component: Reservar, title: 'Reservar cancha' },
  { path: 'campeonatos', component: CampeonatosList, title: 'Campeonatos' },
  { path: 'campeonatos/:id', component: CampeonatoDetalle, title: 'Campeonato' },
  { path: 'login', component: Login, title: 'Iniciar sesión' },
  {
    path: 'admin',
    canActivate: [authGuard],
    children: [
      { path: '', component: Admin, title: 'Administración' },
      { path: 'canchas', component: AdminCanchas, title: 'Administrar canchas' },
      { path: 'canchas/nueva', component: CanchaForm, title: 'Nueva cancha' },
      { path: 'canchas/:id/editar', component: CanchaForm, title: 'Editar cancha' },
      { path: 'reservas', component: AdminReservas, title: 'Reservas' },
      { path: 'campeonatos', component: AdminCampeonatos, title: 'Administrar campeonatos' },
      { path: 'campeonatos/nuevo', component: CampeonatoForm, title: 'Nuevo campeonato' },
      { path: 'campeonatos/:id/editar', component: CampeonatoForm, title: 'Editar campeonato' },
      { path: 'campeonatos/:id/gestion', component: AdminTorneo, title: 'Gestionar torneo' },
      { path: 'reportes', component: AdminReportes, title: 'Reportes' }
    ]
  },
  { path: '**', redirectTo: '' }
];
'@

Escribir 'components\admin-reportes\admin-reportes.css' @'
.page { max-width: 1150px; margin: 28px auto; padding: 0 20px 40px; color: #1f2937; }
.back { color: #2563eb; text-decoration: none; font-weight: 600; font-size: 14px; }
h1 { margin: 8px 0 4px; }
.intro { color: #64748b; margin: 0; }
.page-header { display: flex; justify-content: space-between; align-items: flex-end; flex-wrap: wrap; gap: 12px; }
.csv { padding: 10px 16px; border: none; border-radius: 8px; background: #166534; color: white; font-weight: 700; cursor: pointer; }
.csv:disabled { background: #86efac; cursor: default; }

.filtros { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin: 18px 0; }
.periodos { display: flex; gap: 6px; flex-wrap: wrap; }
.periodos button { padding: 7px 14px; border: 1px solid #cbd5e1; border-radius: 999px; background: white; color: #334155; font-weight: 600; cursor: pointer; }
.periodos button.activo { background: #1e3a8a; border-color: #1e3a8a; color: white; }
.rango { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; font-size: 14px; color: #475569; }
.rango input { margin-left: 4px; padding: 6px 8px; border: 1px solid #cbd5e1; border-radius: 6px; }
.aplicar { padding: 7px 14px; border: none; border-radius: 6px; background: #e0e7ff; color: #1e3a8a; font-weight: 700; cursor: pointer; }

.kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap: 12px; margin-bottom: 18px; }
.kpi { display: flex; flex-direction: column; gap: 4px; padding: 14px 16px; background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px; }
.kpi span { font-size: 13px; color: #64748b; }
.kpi strong { font-size: 24px; color: #0f172a; }
.kpi small { font-size: 12px; color: #64748b; }
.kpi.destacado { background: #f0fdf4; border-color: #bbf7d0; }
.kpi.destacado strong { color: #166534; }

.dos { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 16px; }
@media (max-width: 860px) { .dos { grid-template-columns: 1fr; } }
.panel { padding: 16px 18px; background: white; border: 1px solid #e2e8f0; border-radius: 12px; margin-bottom: 16px; }
.panel h2 { margin: 0 0 14px; font-size: 17px; }
.panel h2 small { font-weight: 400; color: #64748b; font-size: 13px; }

.columnas { display: flex; align-items: flex-end; gap: 10px; height: 220px; overflow-x: auto; }
.columna { display: flex; flex-direction: column; align-items: center; gap: 6px; flex: 1; min-width: 56px; height: 100%; }
.columna .valor { font-size: 12px; font-weight: 700; color: #166534; white-space: nowrap; }
.barra-v { flex: 1; width: 70%; max-width: 46px; display: flex; align-items: flex-end; background: #f1f5f9; border-radius: 6px 6px 0 0; }
.barra-v span { display: block; width: 100%; min-height: 2px; background: #16a34a; border-radius: 6px 6px 0 0; }
.columna .etiqueta { font-size: 12px; color: #475569; white-space: nowrap; }

.canchas { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 14px; }
.fila { display: flex; justify-content: space-between; font-size: 14px; }
.fila span { font-weight: 700; color: #1e3a8a; }
.barra-h { height: 10px; margin: 6px 0 4px; background: #e2e8f0; border-radius: 999px; overflow: hidden; }
.barra-h span { display: block; height: 100%; background: #2563eb; border-radius: 999px; }
.canchas small { color: #64748b; font-size: 12px; }

.mapa { display: grid; gap: 3px; overflow-x: auto; font-size: 11px; }
.mapa .hora { text-align: center; color: #64748b; }
.mapa .dia { display: flex; align-items: center; color: #334155; font-weight: 600; }
.celda { display: flex; align-items: center; justify-content: center; height: 26px; border-radius: 4px; border: 1px solid #f1f5f9; color: #14532d; font-weight: 700; }
.celda.oscura { color: white; }

table { width: 100%; border-collapse: collapse; font-size: 14px; }
th, td { padding: 9px 10px; text-align: left; border-bottom: 1px solid #f1f5f9; }
th { font-size: 12px; color: #64748b; background: #f8fafc; text-transform: uppercase; }

.message { color: #2563eb; font-weight: 600; }
.error { padding: 10px 14px; color: #991b1b; background: #fee2e2; border-radius: 8px; font-weight: 600; }
.vacio { padding: 18px; text-align: center; color: #64748b; background: #f8fafc; border-radius: 12px; }
'@

Escribir 'components\admin-reportes\admin-reportes.html' @'
<section class="page">
  <div class="page-header">
    <div>
      <a class="back" routerLink="/admin">← Panel de administración</a>
      <h1>Reportes</h1>
      <p class="intro">Ingresos, ocupación y horas pico del recinto. Las reservas canceladas no suman ingresos.</p>
    </div>
    <button type="button" class="csv" [disabled]="descargando() || !reporte()" (click)="descargarCsv()">
      {{ descargando() ? 'Descargando...' : '⬇ Exportar CSV' }}
    </button>
  </div>

  <div class="filtros">
    <div class="periodos" role="group" aria-label="Período del reporte">
      @for (p of periodos; track p.id) {
        <button type="button" [class.activo]="periodo() === p.id" [attr.aria-pressed]="periodo() === p.id"
                (click)="elegir(p.id)">{{ p.titulo }}</button>
      }
    </div>
    <div class="rango">
      <label>Desde <input type="date" [(ngModel)]="desde" (change)="periodo.set('personalizado')" /></label>
      <label>Hasta <input type="date" [(ngModel)]="hasta" (change)="periodo.set('personalizado')" /></label>
      <button type="button" class="aplicar" (click)="consultar()">Aplicar</button>
    </div>
  </div>

  @if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  }

  @if (cargando()) {
    <p class="message">Generando reporte...</p>
  } @else if (reporte(); as r) {
    <!-- Indicadores -->
    <div class="kpis">
      <div class="kpi destacado"><span>Ingresos</span><strong>{{ soles(r.indicadores.ingresos) }}</strong></div>
      <div class="kpi"><span>Reservas</span><strong>{{ r.indicadores.reservas }}</strong></div>
      <div class="kpi"><span>Horas reservadas</span><strong>{{ r.indicadores.horasReservadas }} h</strong></div>
      <div class="kpi"><span>Ocupación</span><strong>{{ r.indicadores.ocupacion }} %</strong></div>
      <div class="kpi"><span>Ticket promedio</span><strong>{{ soles(r.indicadores.ticketPromedio) }}</strong></div>
      <div class="kpi"><span>Cancelaciones</span><strong>{{ r.indicadores.canceladas }}</strong>
        <small>{{ r.indicadores.tasaCancelacion }} % del total</small></div>
    </div>

    @if (sinDatos()) {
      <p class="vacio">No hay reservas en este período. Prueba con otro rango de fechas.</p>
    } @else {
      <div class="dos">
        <!-- Ingresos por mes -->
        <article class="panel">
          <h2>Ingresos por mes</h2>
          <div class="columnas">
            @for (m of r.ingresosPorMes; track m.mes) {
              <div class="columna" [title]="m.reservas + ' reservas'">
                <span class="valor">{{ soles(m.ingresos) }}</span>
                <div class="barra-v"><span [style.height.%]="alturaBarra(m.ingresos)"></span></div>
                <span class="etiqueta">{{ nombreMes(m.mes) }}</span>
              </div>
            }
          </div>
        </article>

        <!-- Ocupación por cancha -->
        <article class="panel">
          <h2>Ocupación por cancha</h2>
          <ul class="canchas">
            @for (c of r.porCancha; track c.idCancha) {
              <li>
                <div class="fila"><strong>{{ c.cancha }}</strong><span>{{ c.ocupacion }} %</span></div>
                <div class="barra-h"><span [style.width.%]="c.ocupacion"></span></div>
                <small>{{ c.reservas }} reservas · {{ c.horas }} h · {{ soles(c.ingresos) }}</small>
              </li>
            }
          </ul>
        </article>
      </div>

      <!-- Mapa de calor -->
      <article class="panel">
        <h2>Horas pico <small>(horas reservadas por día y hora)</small></h2>
        <div class="mapa" [style.grid-template-columns]="'44px repeat(' + r.mapaCalor.horas.length + ', minmax(26px, 1fr))'">
          <span></span>
          @for (h of r.mapaCalor.horas; track h) {
            <span class="hora">{{ h }}</span>
          }
          @for (dia of r.mapaCalor.dias; track dia; let d = $index) {
            <span class="dia">{{ dia }}</span>
            @for (v of r.mapaCalor.valores[d]; track $index; let h = $index) {
              <span class="celda" [style.background]="'rgba(22, 101, 52, ' + intensidad(v) + ')'"
                    [class.oscura]="intensidad(v) > 0.55"
                    [title]="dia + ' ' + r.mapaCalor.horas[h] + ':00 → ' + v + ' h reservadas'">{{ v || '' }}</span>
            }
          }
        </div>
      </article>

      <!-- Clientes frecuentes -->
      <article class="panel">
        <h2>Clientes frecuentes</h2>
        <table>
          <thead><tr><th>#</th><th>Cliente</th><th>Teléfono</th><th>Reservas</th><th>Horas</th><th>Gasto</th></tr></thead>
          <tbody>
            @for (c of r.clientesFrecuentes; track $index; let i = $index) {
              <tr>
                <td>{{ i + 1 }}</td><td>{{ c.nombre }}</td><td>{{ c.telefono || '—' }}</td>
                <td>{{ c.reservas }}</td><td>{{ c.horas }}</td><td>{{ soles(c.gasto) }}</td>
              </tr>
            }
          </tbody>
        </table>
      </article>
    }
  }
</section>
'@

Escribir 'components\admin-reportes\admin-reportes.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminReportes } from './admin-reportes';
import { Reporte } from '../../models/reporte';

describe('AdminReportes', () => {
  let fixture: ComponentFixture<AdminReportes>;
  let component: AdminReportes;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reportes/resumen';

  const reporte: Reporte = {
    desde: '2026-11-01', hasta: '2026-11-30',
    indicadores: { ingresos: 1250.5, reservas: 12, horasReservadas: 18, ocupacion: 10, ticketPromedio: 104.21, canceladas: 2, tasaCancelacion: 14.29 },
    ingresosPorMes: [{ mes: '2026-11', ingresos: 1250.5, reservas: 12 }],
    porCancha: [{ idCancha: 1, cancha: 'Norte', reservas: 12, horas: 18, ingresos: 1250.5, ocupacion: 20 }],
    mapaCalor: { dias: ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'], horas: [8, 9],
      valores: [[0, 1], [0, 0], [0, 0], [0, 0], [2, 0], [0, 0], [0, 0]], maximo: 2 },
    clientesFrecuentes: [{ nombre: 'Ana', telefono: '999', reservas: 3, horas: 4, gasto: 320 }]
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminReportes],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminReportes);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('al abrir consulta el mes actual y muestra los indicadores', async () => {
    const req = httpMock.expectOne((r) => r.url === url);
    const desde = req.request.params.get('desde') ?? '';
    expect(desde.endsWith('-01')).toBe(true);
    req.flush(reporte);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.kpi.destacado')?.textContent).toContain('1,250.5');
    expect(html.textContent).toContain('Nov 2026');
    expect(html.querySelectorAll('.celda').length).toBe(14);
    expect(html.textContent).toContain('Ana');
  });

  it('calcula el mes pasado y valida el rango personalizado', () => {
    httpMock.expectOne((r) => r.url === url).flush(reporte);
    component.elegir('mesPasado');
    const req = httpMock.expectOne((r) => r.url === url);
    expect(req.request.params.get('hasta')! < req.request.params.get('desde')!).toBe(false);
    req.flush(reporte);

    component.desde = '2026-11-30';
    component.hasta = '2026-11-01';
    component.consultar();
    httpMock.expectNone((r) => r.url === url);
    expect(component.errorMessage()).toContain('rango válido');
  });

  it('intensidad del mapa de calor según el máximo', () => {
    httpMock.expectOne((r) => r.url === url).flush(reporte);
    expect(component.intensidad(0)).toBe(0);
    expect(component.intensidad(2)).toBe(1);
    expect(component.intensidad(1)).toBe(0.5);
  });
});
'@

Escribir 'components\admin-reportes\admin-reportes.ts' @'
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ReporteService } from '../../services/reporte.service';
import { ToastService } from '../../services/toast.service';
import { Reporte } from '../../models/reporte';
import { mensajeDeError } from '../../models/api-error';

type Periodo = 'mes' | 'mesPasado' | 'dias30' | 'anio' | 'personalizado';

/** Fecha local "yyyy-MM-dd". */
function iso(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

const MESES = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

/**
 * Reportes de gestión (solo administrador). Gráficos dibujados con CSS, sin librerías externas.
 */
@Component({
  selector: 'app-admin-reportes',
  standalone: true,
  imports: [FormsModule, RouterLink],
  templateUrl: './admin-reportes.html',
  styleUrl: './admin-reportes.css'
})
export class AdminReportes implements OnInit {
  private readonly reporteService = inject(ReporteService);
  private readonly toast = inject(ToastService);

  readonly periodos: { id: Periodo; titulo: string }[] = [
    { id: 'mes', titulo: 'Este mes' },
    { id: 'mesPasado', titulo: 'Mes pasado' },
    { id: 'dias30', titulo: 'Últimos 30 días' },
    { id: 'anio', titulo: 'Este año' },
    { id: 'personalizado', titulo: 'Personalizado' }
  ];

  readonly periodo = signal<Periodo>('mes');
  desde = '';
  hasta = '';

  readonly reporte = signal<Reporte | null>(null);
  readonly cargando = signal(false);
  readonly descargando = signal(false);
  readonly errorMessage = signal('');

  readonly maxIngresoMes = computed(() => Math.max(1, ...(this.reporte()?.ingresosPorMes.map((m) => m.ingresos) ?? [0])));
  readonly sinDatos = computed(() => this.reporte()?.indicadores.reservas === 0);

  ngOnInit(): void {
    this.elegir('mes');
  }

  /** Calcula el rango del período y consulta (salvo "personalizado", que espera a "Aplicar"). */
  elegir(p: Periodo): void {
    this.periodo.set(p);
    const hoy = new Date();
    const y = hoy.getFullYear();
    const m = hoy.getMonth();
    switch (p) {
      case 'mes':
        [this.desde, this.hasta] = [iso(new Date(y, m, 1)), iso(new Date(y, m + 1, 0))];
        break;
      case 'mesPasado':
        [this.desde, this.hasta] = [iso(new Date(y, m - 1, 1)), iso(new Date(y, m, 0))];
        break;
      case 'dias30':
        [this.desde, this.hasta] = [iso(new Date(y, m, hoy.getDate() - 29)), iso(hoy)];
        break;
      case 'anio':
        [this.desde, this.hasta] = [iso(new Date(y, 0, 1)), iso(new Date(y, 11, 31))];
        break;
      case 'personalizado':
        return;
    }
    this.consultar();
  }

  consultar(): void {
    if (!this.desde || !this.hasta || this.hasta < this.desde) {
      this.errorMessage.set('Elige un rango válido: la fecha "hasta" no puede ser anterior a "desde".');
      return;
    }
    this.cargando.set(true);
    this.errorMessage.set('');
    this.reporteService.resumen(this.desde, this.hasta).subscribe({
      next: (r) => {
        this.reporte.set(r);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.reporte.set(null);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible generar el reporte.'));
        this.cargando.set(false);
      }
    });
  }

  descargarCsv(): void {
    this.descargando.set(true);
    this.reporteService.csv(this.desde, this.hasta).subscribe({
      next: (blob) => {
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `reservas_${this.desde}_${this.hasta}.csv`;
        a.click();
        URL.revokeObjectURL(url);
        this.descargando.set(false);
        this.toast.exito('CSV descargado', 'Ábrelo con Excel o Google Sheets.');
      },
      error: (err: HttpErrorResponse) => {
        this.descargando.set(false);
        this.toast.error('No se pudo descargar el CSV', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  /** "2026-11" → "Nov 2026" */
  nombreMes(mes: string): string {
    const [anio, m] = mes.split('-');
    return `${MESES[Number(m) - 1]} ${anio}`;
  }

  alturaBarra(ingresos: number): number {
    return Math.round((ingresos / this.maxIngresoMes()) * 100);
  }

  /** Intensidad del color del mapa de calor (0 = sin reservas). */
  intensidad(valor: number): number {
    const max = this.reporte()?.mapaCalor.maximo ?? 0;
    return max === 0 || valor === 0 ? 0 : Math.max(0.15, valor / max);
  }

  soles(valor: number): string {
    return `S/ ${valor.toLocaleString('es-PE', { minimumFractionDigits: 0, maximumFractionDigits: 2 })}`;
  }
}
'@

Escribir 'components\admin\admin.css' @'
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
'@

Escribir 'components\admin\admin.html' @'
<section class="admin">
  <h1>Panel de administración</h1>
  <p>Sesión iniciada. Elige qué deseas gestionar.</p>
  <div class="opciones">
    <a class="link-button" routerLink="/admin/canchas">Administrar canchas →</a>
    <a class="link-button" routerLink="/admin/reservas">Administrar reservas →</a>
    <a class="link-button" routerLink="/admin/campeonatos">Administrar campeonatos →</a>
    <a class="link-button morado" routerLink="/admin/reportes">📊 Reportes →</a>
    <a class="link-button verde" routerLink="/reservar">Registrar una reserva →</a>
  </div>
</section>
'@

Escribir 'models\reporte.ts' @'
/** GET /api/reportes/resumen (ReporteResponse.java). Solo administrador. */
export interface Reporte {
  desde: string;
  hasta: string;
  indicadores: Indicadores;
  ingresosPorMes: Mes[];
  porCancha: PorCancha[];
  mapaCalor: MapaCalor;
  clientesFrecuentes: ClienteFrecuente[];
}

export interface Indicadores {
  ingresos: number;
  reservas: number;
  horasReservadas: number;
  /** % de horas reservadas sobre las disponibles. */
  ocupacion: number;
  ticketPromedio: number;
  canceladas: number;
  tasaCancelacion: number;
}

/** mes: "yyyy-MM" */
export interface Mes {
  mes: string;
  ingresos: number;
  reservas: number;
}

export interface PorCancha {
  idCancha: number;
  cancha: string;
  reservas: number;
  horas: number;
  ingresos: number;
  ocupacion: number;
}

/** valores[d][h]: d = 0 lunes … 6 domingo; h = índice en "horas". */
export interface MapaCalor {
  dias: string[];
  horas: number[];
  valores: number[][];
  maximo: number;
}

export interface ClienteFrecuente {
  nombre: string;
  telefono: string | null;
  reservas: number;
  horas: number;
  gasto: number;
}
'@

Escribir 'services\reporte.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ReporteService } from './reporte.service';

describe('ReporteService', () => {
  let service: ReporteService;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reportes';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ReporteService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('pide el resumen con el rango de fechas', () => {
    service.resumen('2026-11-01', '2026-11-30').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${url}/resumen`);
    expect(req.request.params.get('desde')).toBe('2026-11-01');
    expect(req.request.params.get('hasta')).toBe('2026-11-30');
    req.flush({});
  });

  it('descarga el CSV como Blob', () => {
    service.csv('2026-11-01', '2026-11-30').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${url}/reservas.csv`);
    expect(req.request.responseType).toBe('blob');
    req.flush(new Blob(['id;fecha']));
  });
});
'@

Escribir 'services\reporte.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Reporte } from '../models/reporte';

/** Reportes de gestión. Requieren JWT (el interceptor agrega el token). */
@Injectable({
  providedIn: 'root'
})
export class ReporteService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/reportes`;

  /** GET /api/reportes/resumen?desde=yyyy-MM-dd&hasta=yyyy-MM-dd */
  resumen(desde: string, hasta: string): Observable<Reporte> {
    return this.http.get<Reporte>(`${this.apiUrl}/resumen`, { params: this.rango(desde, hasta) });
  }

  /** GET /api/reportes/reservas.csv → archivo (se descarga como Blob porque lleva el token). */
  csv(desde: string, hasta: string): Observable<Blob> {
    return this.http.get(`${this.apiUrl}/reservas.csv`, { params: this.rango(desde, hasta), responseType: 'blob' });
  }

  private rango(desde: string, hasta: string): HttpParams {
    return new HttpParams().set('desde', desde).set('hasta', hasta);
  }
}
'@

Write-Host "`nListo: 10 archivos escritos." -ForegroundColor Cyan
