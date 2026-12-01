# Listado de canchas: propuesta B (ficha con ilustracion y horarios de hoy): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\canchas-ficha-frontend.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\package.json")) { Write-Host "No encuentro $base\package.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\app\components\ilustracion-cancha\ilustracion-cancha.ts' @'
import { Component, computed, input, signal } from '@angular/core';

/** Colores del césped según la superficie: [franja base, franja clara]. */
const PALETAS = {
  natural: ['#3d7f2f', '#468c37'],
  sintetico: ['#1f9d4c', '#26ab55']
} as const;

/**
 * Imagen de una cancha.
 * - Si la cancha tiene foto (imagenUrl), muestra la foto.
 * - Si no (o si la foto no carga), dibuja una ilustración en SVG según lo que describe la cancha:
 *   grass natural más oscuro, sintético más brillante y techo con luces si es techada.
 */
@Component({
  selector: 'app-ilustracion-cancha',
  standalone: true,
  templateUrl: './ilustracion-cancha.html',
  styleUrl: './ilustracion-cancha.css'
})
export class IlustracionCancha {
  readonly tipoGrass = input('');
  readonly nombre = input('');
  readonly imagenUrl = input<string | null | undefined>(null);
  readonly etiqueta = input('');

  /** Se activa si la foto no carga: se vuelve a la ilustración. */
  readonly fotoRota = signal(false);

  readonly mostrarFoto = computed(() => !!this.imagenUrl() && !this.fotoRota());
  readonly natural = computed(() => this.tipoGrass().toLowerCase().includes('natural'));
  readonly techada = computed(() => `${this.tipoGrass()} ${this.nombre()}`.toLowerCase().includes('techad'));
  readonly base = computed(() => (this.natural() ? PALETAS.natural[0] : PALETAS.sintetico[0]));
  readonly franja = computed(() => (this.natural() ? PALETAS.natural[1] : PALETAS.sintetico[1]));
}
'@

Escribir 'src\app\components\ilustracion-cancha\ilustracion-cancha.html' @'
<div class="imagen" [style.background]="base()">
  @if (mostrarFoto()) {
    <img [src]="imagenUrl()" [alt]="'Foto de ' + nombre()" loading="lazy" (error)="fotoRota.set(true)" />
  } @else {
    <svg viewBox="0 0 300 200" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <rect x="0" y="0" width="300" height="200" [attr.fill]="base()" />
      @for (y of [0, 56, 112, 168]; track y) {
        <rect x="0" [attr.y]="y" width="300" height="28" [attr.fill]="franja()" />
      }
      <g fill="none" stroke="#ffffff" stroke-opacity="0.85" stroke-width="2">
        <rect x="20" y="20" width="260" height="160" rx="2" />
        <line x1="150" y1="20" x2="150" y2="180" />
        <circle cx="150" cy="100" r="26" />
        <rect x="20" y="62" width="36" height="76" />
        <rect x="244" y="62" width="36" height="76" />
        <rect x="12" y="84" width="8" height="32" />
        <rect x="280" y="84" width="8" height="32" />
      </g>
      <circle cx="150" cy="100" r="3" fill="#ffffff" />
      @if (techada()) {
        <path d="M0 0 H300 V34 Q150 -8 0 34 Z" fill="#1e293b" fill-opacity="0.55" />
        <g stroke="#fde68a" stroke-width="3" stroke-linecap="round">
          <line x1="60" y1="14" x2="82" y2="14" />
          <line x1="139" y1="8" x2="161" y2="8" />
          <line x1="218" y1="14" x2="240" y2="14" />
        </g>
      }
    </svg>
  }
  @if (etiqueta()) {
    <span class="etiqueta">{{ etiqueta() }}</span>
  }
</div>
'@

Escribir 'src\app\components\ilustracion-cancha\ilustracion-cancha.css' @'
:host {
  display: flex;
}

.imagen {
  position: relative;
  flex: 1;
  min-height: 200px;
  overflow: hidden;
}

svg,
img {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  display: block;
  object-fit: cover;
}

.etiqueta {
  position: absolute;
  left: 14px;
  bottom: 14px;
  padding: 6px 12px;
  color: #ffffff;
  background: rgba(15, 23, 42, 0.75);
  border-radius: 999px;
  font-size: 13px;
  font-weight: 700;
}
'@

Escribir 'src\app\components\ilustracion-cancha\ilustracion-cancha.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { IlustracionCancha } from './ilustracion-cancha';

describe('IlustracionCancha', () => {
  let fixture: ComponentFixture<IlustracionCancha>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [IlustracionCancha] }).compileComponents();
    fixture = TestBed.createComponent(IlustracionCancha);
  });

  it('grass natural usa el verde oscuro y una cancha techada dibuja el techo', async () => {
    fixture.componentRef.setInput('tipoGrass', 'Grass natural');
    fixture.componentRef.setInput('nombre', 'Matute');
    await fixture.whenStable();
    expect(fixture.componentInstance.base()).toBe('#3d7f2f');
    expect((fixture.nativeElement as HTMLElement).querySelector('path')).toBeNull();

    fixture.componentRef.setInput('tipoGrass', 'Sintético');
    fixture.componentRef.setInput('nombre', 'Fulbito Techado');
    await fixture.whenStable();
    expect(fixture.componentInstance.base()).toBe('#1f9d4c');
    expect((fixture.nativeElement as HTMLElement).querySelector('path')).not.toBeNull();
  });

  it('con foto muestra la foto y, si no carga, vuelve a la ilustración', async () => {
    fixture.componentRef.setInput('imagenUrl', 'https://ejemplo.com/cancha.jpg');
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('img')).not.toBeNull();

    fixture.componentInstance.fotoRota.set(true);
    await fixture.whenStable();
    expect(html.querySelector('img')).toBeNull();
    expect(html.querySelector('svg')).not.toBeNull();
  });
});
'@

Escribir 'src\app\components\canchas-list\canchas-list.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { Observable, catchError, forkJoin, map, of, switchMap } from 'rxjs';
import { CanchaService } from '../../services/cancha.service';
import { ReservaService } from '../../services/reserva.service';
import { Cancha, nombreModalidad } from '../../models/cancha';
import { Disponibilidad, hhmm, hoyISO } from '../../models/reserva';
import { IlustracionCancha } from '../ilustracion-cancha/ilustracion-cancha';

/** Un bloque de 1 hora de la línea de horarios de hoy. */
export interface BloqueHoy {
  hora: string;
  estado: 'libre' | 'reservado' | 'pasado';
}

/** Lo que muestra cada ficha: la cancha + sus horarios de hoy (si está disponible). */
export interface FichaCancha {
  cancha: Cancha;
  modalidad: string;
  capacidad: string;
  bloques: BloqueHoy[];
  libres: number;
  /** "HH:00" del próximo bloque libre de hoy, o null. */
  proximo: string | null;
  apertura: string;
  cierre: string;
  /** Día que muestra la línea: hoy o, si hoy ya no queda nada libre, mañana. */
  fecha: string;
  dia: 'hoy' | 'mañana';
}

/**
 * Listado público de canchas (propuesta B): ficha por cancha con ilustración o foto,
 * modalidad, capacidad, precio y la línea de horarios de HOY (libre / reservado / ya pasó).
 * Usa endpoints públicos: GET /api/canchas y GET /api/reservas/disponibilidad por cada cancha disponible.
 */
@Component({
  selector: 'app-canchas-list',
  standalone: true,
  imports: [RouterLink, IlustracionCancha],
  templateUrl: './canchas-list.html',
  styleUrl: './canchas-list.css'
})
export class CanchasList implements OnInit {
  private readonly canchaService = inject(CanchaService);
  private readonly reservaService = inject(ReservaService);

  readonly fichas = signal<FichaCancha[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly hoy = hoyISO();
  readonly manana = this.sumarDia(this.hoy);
  readonly fechaTexto = new Date().toLocaleDateString('es-PE', { weekday: 'long', day: 'numeric', month: 'long' });

  ngOnInit(): void {
    this.canchaService.getCanchas().pipe(
      switchMap((canchas) => {
        if (canchas.length === 0) return of([] as FichaCancha[]);
        return forkJoin(canchas.map((c) => this.ficha(c)));
      })
    ).subscribe({
      next: (fichas) => {
        this.fichas.set(fichas);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        console.error('Error HTTP:', err);
        if (err.status === 0) {
          this.errorMessage.set('No hay conexión con el servidor. Verifique que demospring esté corriendo en el puerto 8080.');
        } else if (err.status === 401 || err.status === 403) {
          this.errorMessage.set('No tiene permiso para ver las canchas.');
        } else {
          this.errorMessage.set('No fue posible cargar las canchas. Intente nuevamente.');
        }
        this.loading.set(false);
      }
    });
  }

  /** Para las canchas DISPONIBLES pide los horarios de hoy; si esa consulta falla, la ficha sale sin línea de horarios. */
  private ficha(cancha: Cancha): Observable<FichaCancha> {
    const base: FichaCancha = {
      cancha,
      modalidad: nombreModalidad(cancha.modalidad) || 'Por definir',
      capacidad: cancha.capacidadJugadores ? `${cancha.capacidadJugadores} jugadores` : '—',
      bloques: [],
      libres: 0,
      proximo: null,
      apertura: '08:00',
      cierre: '23:00',
      fecha: this.hoy,
      dia: 'hoy'
    };
    if (cancha.estado !== 'DISPONIBLE') return of(base);
    return this.reservaService.disponibilidad(cancha.id, this.hoy).pipe(
      switchMap((d) => {
        const deHoy: FichaCancha = { ...base, ...this.horarios(d) };
        if (deHoy.libres > 0) return of(deHoy);
        // Hoy ya no queda nada libre (por ejemplo, de noche): se muestran los horarios de mañana
        return this.reservaService.disponibilidad(cancha.id, this.manana).pipe(
          map((m): FichaCancha => ({ ...base, ...this.horarios(m), fecha: this.manana, dia: 'mañana' })),
          catchError(() => of(deHoy))
        );
      }),
      catchError(() => of(base))
    );
  }

  /** Arma los bloques de 1 hora entre apertura y cierre. Un bloque que ya empezó cuenta como "pasado". */
  horarios(d: Disponibilidad, ahora: Date = new Date()): Pick<FichaCancha, 'bloques' | 'libres' | 'proximo' | 'apertura' | 'cierre'> {
    const libres = new Set(d.libres.map((b) => hhmm(b.horaInicio)));
    const apertura = Number(hhmm(d.horaApertura).slice(0, 2));
    const cierre = Number(hhmm(d.horaCierre).slice(0, 2));
    const esHoy = d.fecha === this.hoy;
    const bloques: BloqueHoy[] = [];
    for (let h = apertura; h < cierre; h++) {
      const hora = `${String(h).padStart(2, '0')}:00`;
      const pasado = esHoy && h <= ahora.getHours();
      bloques.push({ hora, estado: pasado ? 'pasado' : libres.has(hora) ? 'libre' : 'reservado' });
    }
    const disponibles = bloques.filter((b) => b.estado === 'libre');
    return {
      bloques,
      libres: disponibles.length,
      proximo: disponibles[0]?.hora ?? null,
      apertura: hhmm(d.horaApertura),
      cierre: hhmm(d.horaCierre)
    };
  }

  /** Marcas de la escala bajo la línea de horarios (cada 4 horas + el cierre). */
  marcas(f: FichaCancha): string[] {
    const horas = f.bloques.filter((_, i) => i % 4 === 0).map((b) => b.hora.slice(0, 2));
    return [...horas, f.cierre.slice(0, 2)];
  }

  private sumarDia(iso: string): string {
    const [a, m, d] = iso.split('-').map(Number);
    const f = new Date(a, m - 1, d + 1);
    return `${f.getFullYear()}-${String(f.getMonth() + 1).padStart(2, '0')}-${String(f.getDate()).padStart(2, '0')}`;
  }

  textoBloque(b: BloqueHoy): string {
    const textos = { libre: 'libre', reservado: 'reservado', pasado: 'ya pasó' };
    return `${b.hora} · ${textos[b.estado]}`;
  }
}
'@

Escribir 'src\app\components\canchas-list\canchas-list.html' @'
<section class="page">
  <div class="page-header">
    <div>
      <h1>Canchas del recinto</h1>
      <p class="intro">Superficie, modalidad, precio y los horarios libres de hoy, para que elijas rápido.</p>
    </div>
    <a class="back-button" routerLink="/">← Volver al inicio</a>
  </div>

  @if (loading()) {
    <p class="message">Cargando canchas...</p>
  } @else if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  } @else {
    <div class="leyenda">
      <span><i class="dot libre"></i>Libre</span>
      <span><i class="dot reservado"></i>Reservado</span>
      <span><i class="dot pasado"></i>Ya pasó</span>
      <span class="fecha">{{ fichas().length }} canchas · Hoy, {{ fechaTexto }}</span>
    </div>

    <div class="fichas">
      @for (f of fichas(); track f.cancha.id) {
        <article class="ficha" [class.no-disponible]="f.cancha.estado !== 'DISPONIBLE'">
          <app-ilustracion-cancha class="imagen" [tipoGrass]="f.cancha.tipoGrass" [nombre]="f.cancha.nombre"
                                  [imagenUrl]="f.cancha.imagenUrl" [etiqueta]="f.cancha.tipoGrass" />

          <div class="cuerpo">
            <div class="cabecera">
              <div>
                <h2>{{ f.cancha.nombre }}</h2>
                <p class="numero">Cancha #{{ f.cancha.id }}</p>
              </div>
              <span class="estado" [class]="'estado-' + f.cancha.estado">{{ f.cancha.estado }}</span>
            </div>

            <div class="datos">
              <div><small>Modalidad</small><strong>{{ f.modalidad }}</strong></div>
              <div><small>Capacidad</small><strong>{{ f.capacidad }}</strong></div>
              <div><small>Precio</small><strong>S/ {{ f.cancha.precioHora }} por hora</strong></div>
            </div>

            @if (f.cancha.estado === 'DISPONIBLE') {
              @if (f.bloques.length) {
                <div class="horarios">
                  <div class="horarios-titulo">
                    <span>Horarios de {{ f.dia }} ({{ f.apertura }} – {{ f.cierre }})</span>
                    <strong>{{ f.libres ? f.libres + ' libres · próximo ' + f.proximo : 'Sin horarios libres ' + f.dia }}</strong>
                  </div>
                  <div class="linea" [style.grid-template-columns]="'repeat(' + f.bloques.length + ', minmax(0, 1fr))'"
                       role="img" [attr.aria-label]="f.libres + ' horarios libres ' + f.dia">
                    @for (b of f.bloques; track b.hora) {
                      <span class="bloque" [class]="b.estado" [title]="textoBloque(b)"></span>
                    }
                  </div>
                  <div class="escala">
                    @for (m of marcas(f); track $index) { <span>{{ m }}</span> }
                  </div>
                </div>
              }

              <div class="acciones">
                @if (f.proximo) {
                  <a class="principal" routerLink="/reservar"
                     [queryParams]="{ cancha: f.cancha.id, fecha: f.fecha, hora: f.proximo }">
                    Reservar {{ f.dia === 'mañana' ? 'mañana ' : '' }}a las {{ f.proximo }}
                  </a>
                }
                <a class="secundario" routerLink="/reservar" [queryParams]="{ cancha: f.cancha.id }">
                  {{ f.proximo ? 'Ver todos los horarios' : 'Ver otros días' }}
                </a>
              </div>
            } @else {
              <p class="aviso">
                {{ f.cancha.estado === 'MANTENIMIENTO' ? 'En mantenimiento' : 'Fuera de servicio' }}: no recibe reservas por ahora.
                Te avisaremos en la portada cuando vuelva a estar disponible.
              </p>
            }
          </div>
        </article>
      } @empty {
        <p class="message">No hay canchas registradas para mostrar.</p>
      }
    </div>
  }
</section>
'@

Escribir 'src\app\components\canchas-list\canchas-list.css' @'
.page {
  max-width: 1160px;
  margin: 32px auto;
  padding: 0 20px 48px;
  color: #0f172a;
}

.page-header {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  flex-wrap: wrap;
  gap: 16px;
}

h1 {
  margin: 0;
  font-size: 32px;
  letter-spacing: -0.02em;
}

.intro {
  margin: 8px 0 0;
  color: #475569;
}

.back-button {
  padding: 10px 16px;
  color: #1e3a8a;
  background: #e0e7ff;
  border-radius: 10px;
  text-decoration: none;
  font-weight: 700;
}

.leyenda {
  display: flex;
  flex-wrap: wrap;
  gap: 18px;
  align-items: center;
  margin: 22px 0 18px;
  color: #475569;
  font-size: 13px;
}

.leyenda span {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}

.leyenda .fecha {
  margin-left: auto;
}

.dot {
  width: 14px;
  height: 14px;
  border-radius: 4px;
}

.libre {
  background: #22c55e;
}

.reservado {
  background: #f87171;
}

.pasado {
  background: #cbd5e1;
}

.fichas {
  display: flex;
  flex-direction: column;
  gap: 18px;
}

.ficha {
  display: flex;
  flex-wrap: wrap;
  overflow: hidden;
  background: #ffffff;
  border: 1px solid #e2e8f0;
  border-radius: 16px;
  box-shadow: 0 4px 14px rgba(15, 23, 42, 0.06);
}

.imagen {
  flex: 1 1 260px;
  max-width: 100%;
  min-height: 200px;
}

.no-disponible .imagen {
  filter: grayscale(0.55);
}

.cuerpo {
  flex: 999 1 420px;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding: 20px 22px;
}

.cabecera {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  flex-wrap: wrap;
  gap: 12px;
}

h2 {
  margin: 0;
  font-size: 22px;
}

.numero {
  margin: 4px 0 0;
  color: #64748b;
  font-size: 14px;
}

.estado {
  padding: 6px 12px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 800;
}

.estado-DISPONIBLE {
  color: #166534;
  background: #dcfce7;
}

.estado-MANTENIMIENTO {
  color: #9a3412;
  background: #ffedd5;
}

.estado-INACTIVA {
  color: #475569;
  background: #e2e8f0;
}

.datos {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 10px;
}

.datos div {
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding: 10px 12px;
  background: #f8fafc;
  border-radius: 10px;
}

.datos small {
  color: #64748b;
  font-size: 12px;
}

.horarios-titulo {
  display: flex;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 6px;
  margin-bottom: 6px;
  color: #475569;
  font-size: 13px;
}

.horarios-titulo strong {
  color: #15803d;
}

.linea {
  display: grid;
  gap: 3px;
}

.bloque {
  height: 26px;
  border-radius: 4px;
}

.escala {
  display: flex;
  justify-content: space-between;
  margin-top: 4px;
  color: #64748b;
  font-size: 11px;
}

.acciones {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}

.acciones a {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  padding: 0 18px;
  border-radius: 10px;
  font-weight: 700;
  font-size: 14px;
  text-decoration: none;
}

.principal {
  color: #ffffff;
  background: #16a34a;
}

.principal:hover {
  background: #15803d;
}

.secundario {
  color: #1e3a8a;
  background: #eef2ff;
}

.aviso {
  margin: 0;
  padding: 12px 14px;
  color: #9a3412;
  background: #fff7ed;
  border-radius: 10px;
  font-size: 14px;
  font-weight: 600;
}

.message {
  color: #64748b;
}

.error {
  padding: 10px 14px;
  color: #991b1b;
  background: #fee2e2;
  border-radius: 8px;
  font-weight: 600;
}

@media (max-width: 560px) {
  .datos {
    grid-template-columns: 1fr;
  }
}
'@

Escribir 'src\app\components\canchas-list\canchas-list.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CanchasList } from './canchas-list';
import { Cancha } from '../../models/cancha';
import { Disponibilidad } from '../../models/reserva';
import { PageResponse } from '../../models/page-response';

describe('CanchasList', () => {
  let fixture: ComponentFixture<CanchasList>;
  let component: CanchasList;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas';
  const urlDisponibilidad = 'http://localhost:8080/api/reservas/disponibilidad';

  const canchas: Cancha[] = [
    { id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético FIFA Pro', precioHora: 80, estado: 'DISPONIBLE',
      modalidad: 'FUTBOL_7', capacidadJugadores: 14, imagenUrl: null },
    { id: 2, nombre: 'Fulbito Techado', tipoGrass: 'Sintético', precioHora: 70, estado: 'MANTENIMIENTO' }
  ];

  // Día futuro: ningún bloque cuenta como "ya pasó". 08–12 con 09–10 ocupado.
  const disponibilidad: Disponibilidad = {
    idCancha: 1, canchaNombre: 'Cancha Norte', estadoCancha: 'DISPONIBLE', precioHora: 80, fecha: '2099-01-01',
    horaApertura: '08:00:00', horaCierre: '12:00:00', ocupados: [{ horaInicio: '09:00:00', horaFin: '10:00:00' }],
    libres: [
      { horaInicio: '08:00:00', horaFin: '09:00:00' },
      { horaInicio: '10:00:00', horaFin: '11:00:00' },
      { horaInicio: '11:00:00', horaFin: '12:00:00' }
    ]
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [CanchasList],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(CanchasList);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges(); // dispara ngOnInit → GET /api/canchas
  });

  afterEach(() => httpMock.verify());

  function responderCanchas(): void {
    const respuesta: PageResponse<Cancha> = { contenido: canchas, pagina: 0, tamanio: 100, totalElementos: 2, totalPaginas: 1 };
    httpMock.expectOne((req) => req.url === url).flush(respuesta);
  }

  it('muestra una ficha por cancha con modalidad, capacidad y precio', async () => {
    responderCanchas();
    // Solo la cancha DISPONIBLE pide sus horarios de hoy
    const req = httpMock.expectOne((r) => r.url === urlDisponibilidad);
    expect(req.request.params.get('idCancha')).toBe('1');
    req.flush(disponibilidad);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelectorAll('.ficha').length).toBe(2);
    expect(html.textContent).toContain('Fútbol 7');
    expect(html.textContent).toContain('14 jugadores');
    expect(html.textContent).toContain('En mantenimiento');
    expect(html.querySelectorAll('app-ilustracion-cancha svg').length).toBe(2);
  });

  function sinCanchas(): void {
    httpMock.expectOne((req) => req.url === url).flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  }

  it('arma la línea de horarios: libres, reservados y el próximo libre', () => {
    sinCanchas();
    const r = component.horarios(disponibilidad);
    expect(r.bloques.map((b) => b.estado)).toEqual(['libre', 'reservado', 'libre', 'libre']);
    expect(r.libres).toBe(3);
    expect(r.proximo).toBe('08:00');
  });

  it('hoy, los bloques que ya empezaron cuentan como "ya pasó"', () => {
    sinCanchas();
    const hoy = { ...disponibilidad, fecha: component.hoy };
    const r = component.horarios(hoy, new Date(2099, 0, 1, 9, 30));
    expect(r.bloques.map((b) => b.estado)).toEqual(['pasado', 'pasado', 'libre', 'libre']);
    expect(r.proximo).toBe('10:00');
  });

  it('muestra un mensaje si el backend no responde', async () => {
    httpMock.expectOne((req) => req.url === url).error(new ProgressEvent('error'), { status: 0 });
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.error')?.textContent).toContain('puerto 8080');
  });

  it('si hoy ya no queda nada libre, muestra los horarios de mañana', async () => {
    httpMock.expectOne((req) => req.url === url).flush({ contenido: [canchas[0]], pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1 });
    const llenoHoy: Disponibilidad = { ...disponibilidad, fecha: component.hoy, libres: [] };
    httpMock.expectOne((r) => r.url === urlDisponibilidad && r.params.get('fecha') === component.hoy).flush(llenoHoy);
    httpMock.expectOne((r) => r.url === urlDisponibilidad && r.params.get('fecha') === component.manana)
      .flush({ ...disponibilidad, fecha: component.manana });
    await fixture.whenStable();

    const f = component.fichas()[0];
    expect(f.dia).toBe('mañana');
    expect(f.fecha).toBe(component.manana);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Horarios de mañana');
  });
});
'@

Write-Host "`nListo: 8 archivos escritos." -ForegroundColor Cyan
