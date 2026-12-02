# Comprobante de pago (recibo) - frontend: escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: cd C:\Angular\canchas-angular ; powershell -ExecutionPolicy Bypass -File .\comprobante-frontend.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\angular.json")) { Write-Host "No encuentro $base\angular.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\styles.css' @'
/* You can add global styles to this file, and also import other style files */

/*
 * Impresión del comprobante de pago (componente comprobante-pago).
 * Al pulsar "Imprimir / Guardar PDF" el recibo se copia a <div class="zona-impresion"> al final del <body>
 * y solo esa zona sale en la hoja; el resto de la página se oculta mientras se imprime.
 */
.zona-impresion {
  display: none;
}

@media print {
  body.imprimiendo-comprobante > *:not(.zona-impresion) {
    display: none !important;
  }

  body.imprimiendo-comprobante > .zona-impresion {
    display: block;
    padding: 0;
  }

  body.imprimiendo-comprobante .zona-impresion .comprobante-hoja {
    max-width: 640px;
    margin: 0 auto;
    border: none;
  }
}
'@

Escribir 'src\app\models\comprobante.ts' @'
import { MetodoPago, EstadoReserva } from './reserva';

/**
 * Comprobante de pago (recibo interno) de una reserva pagada (ComprobanteResponse.java).
 * GET /api/mis-reservas/{id}/comprobante (cliente) o GET /api/reservas/{id}/comprobante (admin).
 * No reemplaza a una boleta de venta electrónica de SUNAT.
 */
export interface Comprobante {
  /** Serie y correlativo, ej. "R001-00000012". */
  numero: string;
  /** Fecha y hora del pago aprobado, "yyyy-MM-ddTHH:mm:ss". */
  fechaEmision: string;
  idReserva: number;
  clienteNombre: string;
  clienteEmail: string | null;
  clienteTelefono: string | null;
  canchaNombre: string;
  fechaReserva: string;
  horaInicio: string;
  horaFin: string;
  horas: number;
  precioHora: number;
  total: number;
  metodoPago: MetodoPago;
  /** Número de operación de Mercado Pago (null en efectivo). */
  idOperacion: string | null;
  estadoReserva: EstadoReserva;
}
'@

Escribir 'src\app\services\comprobante.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Comprobante } from '../models/comprobante';

/** Comprobantes de pago (recibos) de reservas ya pagadas con Yape o en efectivo. */
@Injectable({
  providedIn: 'root'
})
export class ComprobanteService {
  private readonly http = inject(HttpClient);

  /** GET /api/mis-reservas/{id}/comprobante → solo reservas propias del cliente. 404 si aún no está pagada. */
  deMiReserva(idReserva: number): Observable<Comprobante> {
    return this.http.get<Comprobante>(`${API_URL}/mis-reservas/${idReserva}/comprobante`);
  }

  /** GET /api/reservas/{id}/comprobante → cualquier reserva (solo ADMIN). 404 si aún no está pagada. */
  deReserva(idReserva: number): Observable<Comprobante> {
    return this.http.get<Comprobante>(`${API_URL}/reservas/${idReserva}/comprobante`);
  }
}
'@

Escribir 'src\app\services\comprobante.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComprobanteService } from './comprobante.service';

describe('ComprobanteService', () => {
  let service: ComprobanteService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ComprobanteService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('el cliente pide el comprobante de su reserva', () => {
    service.deMiReserva(7).subscribe();
    const req = httpMock.expectOne(`${API}/mis-reservas/7/comprobante`);
    expect(req.request.method).toBe('GET');
    req.flush({});
  });

  it('el administrador pide el comprobante de cualquier reserva', () => {
    service.deReserva(9).subscribe();
    const req = httpMock.expectOne(`${API}/reservas/9/comprobante`);
    expect(req.request.method).toBe('GET');
    req.flush({});
  });
});
'@

Escribir 'src\app\components\comprobante-pago\comprobante-pago.ts' @'
import { Component, DOCUMENT, ElementRef, OnDestroy, OnInit, inject, input, output, signal, viewChild } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ComprobanteService } from '../../services/comprobante.service';
import { Comprobante } from '../../models/comprobante';
import { hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { RECINTO } from '../../recinto.config';

/**
 * Comprobante de pago (recibo) de una reserva pagada con Yape o en efectivo, en una ventana encima de la página.
 * "Imprimir / Guardar PDF" usa la impresión del navegador: ahí se elige la impresora o "Guardar como PDF".
 * - admin = false → GET /api/mis-reservas/{id}/comprobante (solo reservas propias)
 * - admin = true  → GET /api/reservas/{id}/comprobante
 */
@Component({
  selector: 'app-comprobante-pago',
  standalone: true,
  templateUrl: './comprobante-pago.html',
  styleUrl: './comprobante-pago.css',
  host: { '(document:keydown.escape)': 'cerrar.emit()' }
})
export class ComprobantePago implements OnInit, OnDestroy {
  private readonly servicio = inject(ComprobanteService);
  private readonly document = inject(DOCUMENT);

  readonly idReserva = input.required<number>();
  readonly admin = input(false);
  readonly cerrar = output<void>();

  readonly comprobante = signal<Comprobante | null>(null);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');

  private readonly hoja = viewChild<ElementRef<HTMLElement>>('hoja');
  private limpiarImpresion: (() => void) | null = null;

  protected readonly recinto = RECINTO;
  protected readonly hhmm = hhmm;

  ngOnInit(): void {
    const id = this.idReserva();
    const peticion = this.admin() ? this.servicio.deReserva(id) : this.servicio.deMiReserva(id);
    peticion.subscribe({
      next: (c) => {
        this.comprobante.set(c);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.cargando.set(false);
        this.errorMessage.set(mensajeDeError(err, 'No se pudo obtener el comprobante.'));
      }
    });
  }

  /**
   * Copia el recibo a una zona al final del <body> y manda a imprimir solo esa zona
   * (las reglas @media print están en styles.css). Al terminar se borra la copia.
   */
  imprimir(): void {
    const hoja = this.hoja()?.nativeElement;
    const ventana = this.document.defaultView;
    if (!hoja || !ventana) return;

    this.limpiarImpresion?.();
    const zona = this.document.createElement('div');
    zona.className = 'zona-impresion';
    zona.appendChild(hoja.cloneNode(true));
    this.document.body.appendChild(zona);
    this.document.body.classList.add('imprimiendo-comprobante');

    this.limpiarImpresion = () => {
      zona.remove();
      this.document.body.classList.remove('imprimiendo-comprobante');
      this.limpiarImpresion = null;
    };
    ventana.addEventListener('afterprint', () => this.limpiarImpresion?.(), { once: true });
    ventana.print();
  }

  ngOnDestroy(): void {
    this.limpiarImpresion?.();
  }

  /** "2026-12-05" → "05/12/2026" */
  fecha(iso: string): string {
    const [a, m, d] = iso.substring(0, 10).split('-');
    return `${d}/${m}/${a}`;
  }

  /** "2026-12-01T10:15:02" → "01/12/2026 10:15" */
  fechaHora(iso: string): string {
    return `${this.fecha(iso)} ${iso.substring(11, 16)}`;
  }

  soles(monto: number): string {
    return `S/ ${monto.toFixed(2)}`;
  }

  horas(h: number): string {
    return Number.isInteger(h) ? `${h}` : h.toFixed(1);
  }

  medio(c: Comprobante): string {
    return c.metodoPago === 'YAPE' ? 'Yape (Mercado Pago)' : 'Efectivo en el recinto';
  }
}
'@

Escribir 'src\app\components\comprobante-pago\comprobante-pago.html' @'
<div class="fondo" (click)="cerrar.emit()">
  <div class="dialogo" role="dialog" aria-modal="true" aria-label="Comprobante de pago" (click)="$event.stopPropagation()">
    <div class="barra">
      <strong>🧾 Comprobante de pago</strong>
      <div class="acciones">
        <button type="button" class="imprimir" [disabled]="!comprobante()" (click)="imprimir()">
          Imprimir / Guardar PDF
        </button>
        <button type="button" class="cerrar" aria-label="Cerrar" (click)="cerrar.emit()">✕</button>
      </div>
    </div>

    @if (cargando()) {
      <p class="message">Cargando comprobante...</p>
    } @else if (errorMessage()) {
      <p class="error">{{ errorMessage() }}</p>
    } @else if (comprobante(); as c) {
      <article class="comprobante-hoja" #hoja>
        <header class="encabezado">
          <div class="emisor">
            <strong>{{ recinto.nombre }}</strong>
            <span>{{ recinto.direccion }}, {{ recinto.distrito }}</span>
            <span>{{ recinto.horario }}</span>
          </div>
          <div class="caja-numero">
            <span>RECIBO DE PAGO</span>
            <strong>{{ c.numero }}</strong>
          </div>
        </header>

        <dl class="datos">
          <div><dt>Fecha de emisión</dt><dd>{{ fechaHora(c.fechaEmision) }}</dd></div>
          <div><dt>Reserva</dt><dd>#{{ c.idReserva }}</dd></div>
          <div><dt>Cliente</dt><dd>{{ c.clienteNombre }}</dd></div>
          @if (c.clienteEmail) {
            <div><dt>Correo</dt><dd>{{ c.clienteEmail }}</dd></div>
          }
          @if (c.clienteTelefono) {
            <div><dt>Teléfono</dt><dd>{{ c.clienteTelefono }}</dd></div>
          }
        </dl>

        <table class="detalle">
          <thead>
            <tr><th>Descripción</th><th class="num">Horas</th><th class="num">P. unit.</th><th class="num">Importe</th></tr>
          </thead>
          <tbody>
            <tr>
              <td>
                Alquiler de {{ c.canchaNombre }}<br />
                <small>{{ fecha(c.fechaReserva) }} · {{ hhmm(c.horaInicio) }}–{{ hhmm(c.horaFin) }}</small>
              </td>
              <td class="num">{{ horas(c.horas) }}</td>
              <td class="num">{{ soles(c.precioHora) }}</td>
              <td class="num">{{ soles(c.total) }}</td>
            </tr>
          </tbody>
        </table>

        <div class="total">
          <span>TOTAL PAGADO</span>
          <strong>{{ soles(c.total) }}</strong>
        </div>

        <div class="pago">
          <div><span>Medio de pago</span><strong [class.yape]="c.metodoPago === 'YAPE'">{{ medio(c) }}</strong></div>
          @if (c.idOperacion) {
            <div><span>N° de operación</span><strong>{{ c.idOperacion }}</strong></div>
          }
          <div><span>Estado</span><strong class="pagado">PAGADO</strong></div>
        </div>

        @if (c.estadoReserva === 'CANCELADA') {
          <p class="anulada">La reserva fue cancelada después del pago. Consulta la devolución con el recinto.</p>
        }

        <footer class="pie">
          Comprobante interno de pago. No es una boleta ni factura electrónica (SUNAT).<br />
          ¡Gracias por jugar en {{ recinto.nombre }}!
        </footer>
      </article>
    }
  </div>
</div>
'@

Escribir 'src\app\components\comprobante-pago\comprobante-pago.css' @'
.fondo {
  position: fixed;
  inset: 0;
  z-index: 1000;
  display: flex;
  align-items: flex-start;
  justify-content: center;
  padding: 32px 12px;
  overflow-y: auto;
  background: rgba(15, 23, 42, 0.55);
}

.dialogo {
  width: 100%;
  max-width: 560px;
  padding: 16px;
  background: #f1f5f9;
  border-radius: 12px;
  box-shadow: 0 20px 50px rgba(0, 0, 0, 0.3);
}

.barra {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  margin-bottom: 12px;
  color: #1e293b;
}

.acciones {
  display: flex;
  gap: 8px;
}

.imprimir {
  padding: 7px 14px;
  color: white;
  background: #1e3a8a;
  border: none;
  border-radius: 6px;
  font-weight: 700;
  cursor: pointer;
}

.imprimir:disabled {
  opacity: 0.5;
  cursor: default;
}

.cerrar {
  width: 34px;
  color: #475569;
  background: white;
  border: 1px solid #cbd5e1;
  border-radius: 6px;
  cursor: pointer;
}

.message {
  color: #475569;
}

.error {
  padding: 10px 12px;
  color: #991b1b;
  background: #fee2e2;
  border-radius: 8px;
}

.comprobante-hoja {
  padding: 24px;
  color: #0f172a;
  font-size: 14px;
  background: white;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
}

.encabezado {
  display: flex;
  justify-content: space-between;
  gap: 16px;
  padding-bottom: 14px;
  border-bottom: 2px solid #0f172a;
}

.emisor {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.emisor strong {
  font-size: 18px;
}

.emisor span {
  color: #475569;
  font-size: 12px;
}

.caja-numero {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-width: 150px;
  padding: 8px 12px;
  border: 2px solid #1e3a8a;
  border-radius: 6px;
  text-align: center;
}

.caja-numero span {
  color: #1e3a8a;
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.06em;
}

.caja-numero strong {
  font-family: Consolas, monospace;
  font-size: 15px;
}

.datos {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 8px 16px;
  margin: 16px 0;
}

.datos dt {
  color: #64748b;
  font-size: 11px;
  text-transform: uppercase;
}

.datos dd {
  margin: 0;
  font-weight: 600;
  overflow-wrap: anywhere;
}

.detalle {
  width: 100%;
  border-collapse: collapse;
}

.detalle th {
  padding: 6px 8px;
  color: #334155;
  font-size: 12px;
  text-align: left;
  background: #f1f5f9;
}

.detalle td {
  padding: 8px;
  border-bottom: 1px solid #e2e8f0;
  vertical-align: top;
}

.detalle small {
  color: #64748b;
}

.num {
  text-align: right !important;
  white-space: nowrap;
}

.total {
  display: flex;
  justify-content: flex-end;
  align-items: baseline;
  gap: 16px;
  margin-top: 12px;
}

.total span {
  color: #475569;
  font-size: 12px;
  font-weight: 700;
}

.total strong {
  font-size: 22px;
}

.pago {
  display: grid;
  gap: 4px;
  margin-top: 16px;
  padding: 10px 12px;
  background: #f8fafc;
  border-radius: 6px;
}

.pago div {
  display: flex;
  justify-content: space-between;
  gap: 12px;
}

.pago span {
  color: #64748b;
}

.yape {
  color: #742284;
}

.pagado {
  color: #15803d;
}

.anulada {
  margin: 12px 0 0;
  padding: 8px 10px;
  color: #92400e;
  background: #fef3c7;
  border-radius: 6px;
  font-size: 13px;
}

.pie {
  margin-top: 18px;
  padding-top: 10px;
  color: #64748b;
  font-size: 11px;
  text-align: center;
  border-top: 1px dashed #cbd5e1;
}

@media (max-width: 520px) {
  .encabezado {
    flex-direction: column;
  }

  .datos {
    grid-template-columns: 1fr;
  }
}
'@

Escribir 'src\app\components\comprobante-pago\comprobante-pago.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComprobantePago } from './comprobante-pago';
import { Comprobante } from '../../models/comprobante';

describe('ComprobantePago', () => {
  let fixture: ComponentFixture<ComprobantePago>;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  const comprobante: Comprobante = {
    numero: 'R001-00000012', fechaEmision: '2026-12-01T10:15:02', idReserva: 7,
    clienteNombre: 'Ana Pérez', clienteEmail: 'ana@gmail.com', clienteTelefono: '987654321',
    canchaNombre: 'Cancha Norte', fechaReserva: '2026-12-05', horaInicio: '18:00:00', horaFin: '20:00:00',
    horas: 2, precioHora: 70, total: 140, metodoPago: 'YAPE', idOperacion: '1325874', estadoReserva: 'CONFIRMADA'
  };

  function crear(admin: boolean): void {
    TestBed.configureTestingModule({
      imports: [ComprobantePago],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    fixture = TestBed.createComponent(ComprobantePago);
    fixture.componentRef.setInput('idReserva', 7);
    fixture.componentRef.setInput('admin', admin);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  }

  afterEach(() => {
    httpMock.verify();
    document.querySelectorAll('.zona-impresion').forEach((z) => z.remove());
    document.body.classList.remove('imprimiendo-comprobante');
  });

  it('el cliente ve su recibo con número, detalle, total y operación de Yape', async () => {
    crear(false);
    httpMock.expectOne(`${API}/mis-reservas/7/comprobante`).flush(comprobante);
    await fixture.whenStable();

    const texto = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(texto).toContain('R001-00000012');
    expect(texto).toContain('Alquiler de Cancha Norte');
    expect(texto).toContain('05/12/2026');
    expect(texto).toContain('S/ 140.00');
    expect(texto).toContain('Yape (Mercado Pago)');
    expect(texto).toContain('1325874');
  });

  it('el admin usa su ruta y ve el error si la reserva aún no está pagada', async () => {
    crear(true);
    httpMock.expectOne(`${API}/reservas/7/comprobante`).flush(
      { status: 404, error: 'Not Found', mensaje: 'La reserva #7 todavia no tiene un pago registrado' },
      { status: 404, statusText: 'Not Found' }
    );
    await fixture.whenStable();

    expect(fixture.componentInstance.errorMessage()).toContain('todavia no tiene un pago');
    const boton = (fixture.nativeElement as HTMLElement).querySelector('button.imprimir') as HTMLButtonElement;
    expect(boton.disabled).toBe(true);
  });

  it('imprimir copia solo el recibo a la zona de impresión y la limpia al terminar', async () => {
    crear(false);
    httpMock.expectOne(`${API}/mis-reservas/7/comprobante`).flush(comprobante);
    await fixture.whenStable();
    const print = vi.spyOn(window, 'print').mockImplementation(() => undefined);

    fixture.componentInstance.imprimir();

    expect(print).toHaveBeenCalled();
    expect(document.body.classList.contains('imprimiendo-comprobante')).toBe(true);
    expect(document.querySelector('.zona-impresion')?.textContent).toContain('R001-00000012');

    window.dispatchEvent(new Event('afterprint'));
    expect(document.querySelector('.zona-impresion')).toBeNull();
    expect(document.body.classList.contains('imprimiendo-comprobante')).toBe(false);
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
import { ComprobantePago } from '../comprobante-pago/comprobante-pago';

/**
 * "Mis reservas" del cliente que entró con Google.
 * Próximas arriba (con botón Cancelar si aún no empiezan) e historial abajo.
 */
@Component({
  selector: 'app-mis-reservas',
  standalone: true,
  imports: [RouterLink, PagoYape, MisInscripciones, ComprobantePago],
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
  /** Reserva cuyo comprobante de pago (recibo) está abierto. */
  readonly comprobanteId = signal<number | null>(null);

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
              @if (r.metodoPago) {
                <button type="button" class="recibo" (click)="comprobanteId.set(r.id)">🧾 Comprobante</button>
              }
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
            <tr><th>#</th><th>Cancha</th><th>Fecha</th><th>Horario</th><th>Total</th><th>Estado</th><th>Recibo</th></tr>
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
                <td>
                  @if (r.metodoPago) {
                    <button type="button" class="recibo" (click)="comprobanteId.set(r.id)">🧾 Ver</button>
                  } @else {
                    —
                  }
                </td>
              </tr>
            }
          </tbody>
        </table>
      </div>
    }
  }

  <app-mis-inscripciones />

  @if (comprobanteId(); as id) {
    <app-comprobante-pago [idReserva]="id" (cerrar)="comprobanteId.set(null)" />
  }
</section>
'@

Escribir 'src\app\components\mis-reservas\mis-reservas.css' @'
.page {
  max-width: 1000px;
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

.saludo {
  display: flex;
  align-items: center;
  gap: 14px;
}

.saludo h1 {
  margin: 0;
}

.avatar {
  width: 52px;
  height: 52px;
  border-radius: 50%;
  border: 2px solid #dbe3ee;
}

.intro {
  margin: 4px 0 0;
  color: #64748b;
}

h2 {
  margin: 28px 0 12px;
  font-size: 19px;
}

.primary-button {
  padding: 10px 16px;
  color: white;
  background: #16a34a;
  border-radius: 8px;
  text-decoration: none;
  font-weight: 600;
}

.vacio {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 12px;
  padding: 40px;
  background: #fff;
  border: 1px dashed #cbd5e1;
  border-radius: 10px;
  color: #475569;
}

.aviso {
  padding: 10px 14px;
  background: #fffbeb;
  border: 1px solid #fcd34d;
  border-radius: 8px;
  color: #92400e;
}

.tarjetas {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 14px;
}

.tarjeta {
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 16px;
  background: #fff;
  border: 1px solid #dbe3ee;
  border-radius: 10px;
  box-shadow: 0 2px 8px #0f172a0d;
}

.tarjeta-top {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
}

.cuando,
.monto {
  margin: 0;
}

.cuando {
  color: #334155;
}

.monto {
  font-size: 18px;
  font-weight: 700;
}

.monto small {
  font-size: 13px;
  font-weight: 400;
  color: #64748b;
}

.chip {
  padding: 3px 10px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 700;
  white-space: nowrap;
}

.chip.pendiente {
  color: #92400e;
  background: #fef3c7;
}

.chip.confirmada {
  color: #166534;
  background: #dcfce7;
}

.chip.cancelada {
  color: #475569;
  background: #e2e8f0;
}

.chip.pagada {
  color: #6b21a8;
  background: #f3e8ff;
}

.botones {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 6px;
}

.yape {
  padding: 6px 14px;
  color: white;
  background: #742284;
  border: none;
  border-radius: 6px;
  font-weight: 700;
  cursor: pointer;
}

.recibo {
  padding: 6px 12px;
  color: #1e3a8a;
  background: #e0e7ff;
  border: none;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
}

.danger {
  padding: 6px 12px;
  color: #b91c1c;
  background: #fee2e2;
  border: none;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
}

.danger:disabled {
  opacity: 0.6;
  cursor: default;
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

.message {
  color: #64748b;
}

.error {
  color: #b91c1c;
  font-weight: 600;
}
'@

Escribir 'src\app\components\admin-reservas\admin-reservas.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { ReservaService } from '../../services/reserva.service';
import { EstadoReserva, Reserva, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';
import { ComprobantePago } from '../comprobante-pago/comprobante-pago';

/**
 * Listado de reservas (solo ADMIN): cancelar o reactivar (PATCH de estado), registrar el cobro en efectivo
 * de las pendientes y eliminar con confirmación. La columna "Pago" muestra si se pagó con Yape o en el recinto.
 */
@Component({
  selector: 'app-admin-reservas',
  standalone: true,
  imports: [RouterLink, ComprobantePago],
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
  /** Reserva cuyo comprobante de pago (recibo) está abierto. */
  readonly comprobanteId = signal<number | null>(null);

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

  /** POST /pago-efectivo: el cliente pagó en el recinto → CONFIRMADA con metodoPago EFECTIVO. */
  cobrarEfectivo(reserva: Reserva): void {
    this.procesandoId.set(reserva.id);
    this.reservaService.registrarPagoEfectivo(reserva.id).subscribe({
      next: (actualizada) => {
        this.reservas.update((lista) => lista.map((r) => (r.id === actualizada.id ? actualizada : r)));
        this.toast.exito(`Reserva #${actualizada.id} cobrada en efectivo`, `S/ ${actualizada.totalPago} · ${actualizada.clienteNombre}`);
        this.procesandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo registrar el cobro', mensajeDeError(err, 'Intenta nuevamente.'));
        this.procesandoId.set(null);
      }
    });
  }

  /** Texto de la columna "Pago". */
  pago(r: Reserva): string {
    if (r.metodoPago === 'YAPE') return 'Yape';
    if (r.metodoPago === 'EFECTIVO') return 'Efectivo';
    if (r.estadoReserva === 'PENDIENTE') return 'Por cobrar';
    return '—';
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
            <th>Pago</th>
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
              <td><span class="pago" [class]="'pago-' + pago(r).replace(' ', '-').toLowerCase()">{{ pago(r) }}</span></td>
              <td class="acciones">
                @if (confirmandoId() === r.id) {
                  <span class="pregunta">¿Eliminar?</span>
                  <button type="button" class="danger" [disabled]="procesandoId() === r.id" (click)="eliminar(r)">Sí</button>
                  <button type="button" class="secondary" (click)="cancelarEliminar()">No</button>
                } @else {
                  @if (r.metodoPago) {
                    <button type="button" class="secondary" (click)="comprobanteId.set(r.id)">🧾 Comprobante</button>
                  }
                  @if (r.estadoReserva === 'PENDIENTE' && !r.metodoPago) {
                    <button type="button" class="success-outline" [disabled]="procesandoId() === r.id"
                            (click)="cobrarEfectivo(r)">Cobrar efectivo</button>
                  }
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
              <td colspan="10" class="vacio">No hay reservas registradas.</td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  }

  @if (comprobanteId(); as id) {
    <app-comprobante-pago [idReserva]="id" [admin]="true" (cerrar)="comprobanteId.set(null)" />
  }
</section>
'@

Escribir 'src\app\components\reservar\reservar.ts' @'
import { Component, DestroyRef, OnInit, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { ReservaService } from '../../services/reserva.service';
import { MisReservasService } from '../../services/mis-reservas.service';
import { AuthService } from '../../services/auth.service';
import { Cancha } from '../../models/cancha';
import { Disponibilidad, Reserva, ReservaClienteRequest, ReservaRequest, hhmm, hoyISO } from '../../models/reserva';
import { Observable } from 'rxjs';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';
import { PagoYape } from '../pago-yape/pago-yape';
import { ComprobantePago } from '../comprobante-pago/comprobante-pago';

/** Un bloque de 1 hora de la grilla ("18:00" → "19:00") y si se puede reservar. */
interface Slot {
  inicio: string;
  fin: string;
  estado: 'libre' | 'ocupado' | 'pasado';
}

/**
 * Página de reservas.
 * - Pública: elegir cancha y fecha → ver horarios libres/ocupados (GET /disponibilidad).
 * - Administrador: seleccionar horario + datos del cliente → POST /api/reservas (CONFIRMADA).
 * - Cliente con Google: seleccionar horario → POST /api/mis-reservas (PENDIENTE, a su nombre).
 *   Si otro usuario reservó ese horario antes, el backend responde 409 y se muestra el mensaje.
 */
@Component({
  selector: 'app-reservar',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink, PagoYape, ComprobantePago],
  templateUrl: './reservar.html',
  styleUrl: './reservar.css'
})
export class Reservar implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly canchaService = inject(CanchaService);
  private readonly reservaService = inject(ReservaService);
  private readonly misReservasService = inject(MisReservasService);
  private readonly route = inject(ActivatedRoute);
  private readonly destroyRef = inject(DestroyRef);
  protected readonly auth = inject(AuthService);
  private readonly toast = inject(ToastService);

  readonly hoy = hoyISO();
  readonly duraciones = [1, 2, 3, 4];

  readonly busqueda = this.fb.nonNullable.group({
    idCancha: [0, [Validators.min(1)]],
    fecha: [this.hoy, [Validators.required]]
  });

  readonly cliente = this.fb.nonNullable.group({
    clienteNombre: ['', [Validators.required, Validators.maxLength(100)]],
    clienteTelefono: ['', [Validators.maxLength(20), Validators.pattern(/^[0-9+ ]*$/)]],
    duracion: [1, [Validators.required]]
  });

  readonly canchas = signal<Cancha[]>([]);
  readonly disponibilidad = signal<Disponibilidad | null>(null);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');
  readonly reservaCreada = signal<Reserva | null>(null);
  /** Formulario de Yape visible debajo de la reserva recién creada por un cliente. */
  readonly pagoAbierto = signal(false);
  /** Comprobante de pago (recibo) de la reserva recién pagada, abierto en una ventana. */
  readonly comprobanteAbierto = signal(false);

  /** Hora de inicio elegida en la grilla ("18:00"), o null. */
  readonly inicioSeleccionado = signal<string | null>(null);
  readonly duracion = signal(1);

  /** Grilla de 1 hora entre apertura y cierre, marcando ocupados y horas ya pasadas. */
  readonly slots = computed<Slot[]>(() => {
    const d = this.disponibilidad();
    if (!d) return [];
    const libres = new Set(d.libres.map((b) => hhmm(b.horaInicio)));
    const apertura = Number(hhmm(d.horaApertura).slice(0, 2));
    const cierre = Number(hhmm(d.horaCierre).slice(0, 2));
    const horaActual = new Date().getHours();
    const esHoy = d.fecha === this.hoy;

    const lista: Slot[] = [];
    for (let h = apertura; h < cierre; h++) {
      const inicio = `${String(h).padStart(2, '0')}:00`;
      const fin = `${String(h + 1).padStart(2, '0')}:00`;
      let estado: Slot['estado'] = libres.has(inicio) ? 'libre' : 'ocupado';
      if (estado === 'libre' && esHoy && h <= horaActual) estado = 'pasado';
      lista.push({ inicio, fin, estado });
    }
    return lista;
  });

  /** Hora de fin según inicio + duración, o null si algún bloque del rango no está libre. */
  readonly finSeleccionado = computed<string | null>(() => {
    const inicio = this.inicioSeleccionado();
    if (!inicio) return null;
    const slots = this.slots();
    const desde = slots.findIndex((s) => s.inicio === inicio);
    const rango = slots.slice(desde, desde + this.duracion());
    if (rango.length < this.duracion() || rango.some((s) => s.estado !== 'libre')) return null;
    return rango[rango.length - 1].fin;
  });

  readonly total = computed(() => (this.disponibilidad()?.precioHora ?? 0) * this.duracion());

  /** Hora que llegó en la URL (?hora=20:00) para seleccionarla cuando cargue la grilla. */
  private horaPendiente: string | null = null;

  ngOnInit(): void {
    this.ponerNombreDelCliente();

    // Preselección desde las tarjetas de inicio: /reservar?cancha=1&fecha=2026-12-05&hora=20:00
    const params = this.route.snapshot.queryParamMap;
    const fechaUrl = params.get('fecha');
    if (fechaUrl && /^\d{4}-\d{2}-\d{2}$/.test(fechaUrl) && fechaUrl >= this.hoy) {
      this.busqueda.controls.fecha.setValue(fechaUrl, { emitEvent: false });
    }
    const horaUrl = params.get('hora');
    this.horaPendiente = horaUrl && /^\d{2}:00$/.test(horaUrl) ? horaUrl : null;

    this.canchaService.getCanchas().subscribe({
      next: (lista) => {
        this.canchas.set(lista);
        const desdeUrl = Number(this.route.snapshot.queryParamMap.get('cancha'));
        const inicial = lista.find((c) => c.id === desdeUrl) ?? lista.find((c) => c.estado === 'DISPONIBLE') ?? lista[0];
        if (inicial) {
          this.busqueda.controls.idCancha.setValue(inicial.id);
        }
      },
      error: (err: HttpErrorResponse) =>
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar las canchas.'))
    });

    this.busqueda.valueChanges
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe(() => this.consultar());

    this.cliente.controls.duracion.valueChanges
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe((valor) => this.duracion.set(Number(valor)));
  }

  consultar(): void {
    const { idCancha, fecha } = this.busqueda.getRawValue();
    if (!idCancha || !fecha) return;

    this.cargando.set(true);
    this.errorMessage.set('');
    this.inicioSeleccionado.set(null);
    this.reservaService.disponibilidad(Number(idCancha), fecha).subscribe({
      next: (d) => {
        this.disponibilidad.set(d);
        this.cargando.set(false);
        if (this.horaPendiente) {
          const slot = this.slots().find((s) => s.inicio === this.horaPendiente && s.estado === 'libre');
          this.horaPendiente = null;
          if (slot) {
            this.seleccionar(slot);
          }
        }
      },
      error: (err: HttpErrorResponse) => {
        this.disponibilidad.set(null);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible consultar la disponibilidad.'));
        this.cargando.set(false);
      }
    });
  }

  /** Pago con Yape aprobado justo después de reservar. */
  alPagar(pagada: Reserva): void {
    this.reservaCreada.set(pagada);
    this.pagoAbierto.set(false);
  }

  seleccionar(slot: Slot): void {
    if (slot.estado !== 'libre') return;
    this.reservaCreada.set(null);
    this.pagoAbierto.set(false);
    this.comprobanteAbierto.set(false);
    this.errorMessage.set('');
    this.inicioSeleccionado.set(slot.inicio);
  }

  /** true si el slot está dentro del rango elegido (para pintarlo). */
  enSeleccion(slot: Slot): boolean {
    const inicio = this.inicioSeleccionado();
    const fin = this.finSeleccionado() ?? (inicio ? this.sumarHoras(inicio, 1) : null);
    return !!inicio && !!fin && slot.inicio >= inicio && slot.fin <= fin;
  }

  reservar(): void {
    const inicio = this.inicioSeleccionado();
    const fin = this.finSeleccionado();
    if (this.cliente.invalid || !inicio || !fin) {
      this.cliente.markAllAsTouched();
      return;
    }

    const { idCancha, fecha } = this.busqueda.getRawValue();
    const datos = this.cliente.getRawValue();
    const telefono = datos.clienteTelefono.trim() || null;
    const esCliente = this.auth.esCliente();

    let peticion: Observable<Reserva>;
    if (esCliente) {
      // El nombre y el estado los pone el backend a partir de la cuenta de Google
      const pedido: ReservaClienteRequest = {
        idCancha: Number(idCancha),
        clienteTelefono: telefono,
        fechaReserva: fecha,
        horaInicio: inicio,
        horaFin: fin
      };
      peticion = this.misReservasService.crear(pedido);
    } else {
      const solicitud: ReservaRequest = {
        idCancha: Number(idCancha),
        clienteNombre: datos.clienteNombre.trim(),
        clienteTelefono: telefono,
        fechaReserva: fecha,
        horaInicio: inicio,
        horaFin: fin,
        estadoReserva: 'CONFIRMADA'
      };
      peticion = this.reservaService.crear(solicitud);
    }

    this.guardando.set(true);
    this.errorMessage.set('');
    peticion.subscribe({
      next: (reserva) => {
        this.guardando.set(false);
        this.reservaCreada.set(reserva);
        this.pagoAbierto.set(esCliente);
        const detalle = `${reserva.canchaNombre}, ${reserva.fechaReserva} ${hhmm(reserva.horaInicio)}–${hhmm(reserva.horaFin)} · S/ ${reserva.totalPago}`;
        if (esCliente) {
          this.toast.exito(`Reserva #${reserva.id} registrada`, `${detalle}. Págala ahora con Yape o en el recinto.`);
        } else {
          this.toast.exito(`Reserva #${reserva.id} confirmada`, detalle);
        }
        this.cliente.reset({ clienteNombre: '', clienteTelefono: '', duracion: 1 });
        this.ponerNombreDelCliente();
        this.consultar(); // refresca la grilla: el horario ya aparece ocupado
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        // 409: alguien reservó ese horario antes (doble reserva evitada por el backend).
        if (err.status === 409) {
          this.consultar(); // la grilla se actualiza y muestra el horario ocupado
          this.toast.error('Horario no disponible', mensajeDeError(err, 'Ese horario ya fue reservado.'));
        } else if (err.status !== 0) {
          this.toast.error('No se pudo registrar la reserva', mensajeDeError(err, 'Intenta nuevamente.'));
        }
      }
    });
  }

  /** El cliente con Google no escribe su nombre: se usa el de su cuenta (y el backend lo vuelve a poner). */
  private ponerNombreDelCliente(): void {
    const usuario = this.auth.usuario();
    if (this.auth.esCliente() && usuario) {
      this.cliente.controls.clienteNombre.setValue(usuario.nombre.slice(0, 100));
    }
  }

  invalido(campo: 'clienteNombre' | 'clienteTelefono'): boolean {
    const control = this.cliente.controls[campo];
    return control.invalid && control.touched;
  }

  protected readonly hhmm = hhmm;

  private sumarHoras(hora: string, horas: number): string {
    return `${String(Number(hora.slice(0, 2)) + horas).padStart(2, '0')}:00`;
  }
}
'@

Escribir 'src\app\components\reservar\reservar.html' @'
<section class="page">
  <h1>Reservar cancha</h1>
  <p class="intro">Elige la cancha y la fecha para ver los horarios disponibles (de 1 hora).</p>

  <form class="busqueda" [formGroup]="busqueda">
    <div class="campo">
      <label for="idCancha">Cancha</label>
      <select id="idCancha" formControlName="idCancha">
        @for (cancha of canchas(); track cancha.id) {
          <option [ngValue]="cancha.id">
            {{ cancha.nombre }} — S/ {{ cancha.precioHora }}/h{{ cancha.estado !== 'DISPONIBLE' ? ' (' + cancha.estado + ')' : '' }}
          </option>
        }
      </select>
    </div>
    <div class="campo">
      <label for="fecha">Fecha</label>
      <input id="fecha" type="date" formControlName="fecha" [min]="hoy" />
    </div>
  </form>

  @if (reservaCreada(); as r) {
    <p class="success">
      ✔ Reserva #{{ r.id }} registrada: {{ r.canchaNombre }}, {{ r.fechaReserva }},
      {{ hhmm(r.horaInicio) }}–{{ hhmm(r.horaFin) }}, a nombre de {{ r.clienteNombre }}. Total: S/ {{ r.totalPago }}
      @if (r.metodoPago === 'YAPE') {
        · <strong>Pagada con Yape</strong>
        · <button type="button" class="enlace-recibo" (click)="comprobanteAbierto.set(true)">🧾 Ver comprobante</button>
      }
      @if (auth.esCliente()) {
        · <a routerLink="/mis-reservas">Ver mis reservas</a>
      }
    </p>
    @if (pagoAbierto() && auth.esCliente() && r.estadoReserva === 'PENDIENTE' && !r.metodoPago) {
      <app-pago-yape [reserva]="r" (pagada)="alPagar($event)" (cerrar)="pagoAbierto.set(false)" />
    }
    @if (comprobanteAbierto() && r.metodoPago) {
      <app-comprobante-pago [idReserva]="r.id" (cerrar)="comprobanteAbierto.set(false)" />
    }
  }
  @if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  }

  @if (cargando()) {
    <p class="message">Consultando disponibilidad...</p>
  } @else if (disponibilidad(); as d) {
    @if (d.estadoCancha !== 'DISPONIBLE') {
      <p class="aviso">Esta cancha está en estado {{ d.estadoCancha }} y no acepta reservas.</p>
    }

    <div class="leyenda">
      <span><i class="dot libre"></i> Libre</span>
      <span><i class="dot ocupado"></i> Ocupado</span>
      <span><i class="dot pasado"></i> Ya pasó</span>
      <span><i class="dot seleccionado"></i> Seleccionado</span>
    </div>

    <div class="grilla">
      @for (slot of slots(); track slot.inicio) {
        <button type="button" class="slot"
                [class]="slot.estado"
                [class.seleccionado]="enSeleccion(slot)"
                [disabled]="slot.estado !== 'libre'"
                (click)="seleccionar(slot)">
          {{ slot.inicio }}<small>– {{ slot.fin }}</small>
        </button>
      }
    </div>

    @if (inicioSeleccionado(); as inicio) {
      @if (auth.autenticado()) {
        <form class="reserva" [formGroup]="cliente" (ngSubmit)="reservar()" novalidate>
          <h2>Datos de la reserva</h2>

          <div class="resumen">
            <span><strong>{{ d.canchaNombre }}</strong> · {{ d.fecha }}</span>
            <span>
              @if (finSeleccionado(); as fin) {
                {{ inicio }} – {{ fin }} · <strong>Total: S/ {{ total() }}</strong>
              } @else {
                <span class="field-error">El rango elegido choca con un horario ocupado o pasa del cierre.</span>
              }
            </span>
          </div>

          <label for="duracion">Duración</label>
          <select id="duracion" formControlName="duracion">
            @for (h of duraciones; track h) {
              <option [ngValue]="h">{{ h }} {{ h === 1 ? 'hora' : 'horas' }}</option>
            }
          </select>

          @if (auth.esCliente()) {
            <p class="a-nombre">A nombre de <strong>{{ auth.usuario()?.nombre }}</strong> ({{ auth.usuario()?.email }})</p>
          } @else {
            <label for="clienteNombre">Nombre del cliente</label>
            <input id="clienteNombre" type="text" formControlName="clienteNombre" maxlength="100"
                   [class.input-error]="invalido('clienteNombre')" />
            @if (invalido('clienteNombre')) {
              <small class="field-error">El nombre del cliente es obligatorio (máx. 100 caracteres).</small>
            }
          }

          <label for="clienteTelefono">Teléfono (opcional)</label>
          <input id="clienteTelefono" type="tel" formControlName="clienteTelefono" maxlength="20"
                 placeholder="Ej. 987654321" [class.input-error]="invalido('clienteTelefono')" />
          @if (invalido('clienteTelefono')) {
            <small class="field-error">Solo números, espacios y "+" (máx. 20).</small>
          }

          @if (auth.esCliente()) {
            <p class="nota-pago">La reserva queda <strong>pendiente de pago</strong>: al confirmarla podrás pagarla al instante con <strong>Yape</strong> o pagar en el recinto antes de jugar.</p>
          }

          <button type="submit" [disabled]="guardando() || !finSeleccionado()">
            {{ guardando() ? 'Reservando...' : (auth.esCliente() ? 'Reservar' : 'Confirmar reserva') }}
          </button>
        </form>
      } @else {
        <p class="aviso">
          Horario {{ inicio }} seleccionado. Para reservarlo,
          <a routerLink="/login" [queryParams]="{ returnUrl: '/reservar' }">inicia sesión con tu cuenta de Google</a>.
        </p>
      }
    }
  }
</section>
'@

Escribir 'src\app\components\reservar\reservar.css' @'
.page {
  max-width: 900px;
  margin: 32px auto;
  padding: 0 20px;
  color: #1f2937;
}

.intro {
  color: #64748b;
}

.busqueda {
  display: flex;
  gap: 16px;
  flex-wrap: wrap;
  margin: 16px 0;
}

.campo {
  display: flex;
  flex-direction: column;
  gap: 4px;
  flex: 1;
  min-width: 220px;
}

label {
  font-weight: 600;
}

input,
select {
  padding: 10px 12px;
  border: 1px solid #cbd5e1;
  border-radius: 8px;
  font-size: 15px;
  background: white;
}

.leyenda {
  display: flex;
  gap: 16px;
  flex-wrap: wrap;
  font-size: 14px;
  color: #475569;
  margin: 12px 0;
}

.dot {
  display: inline-block;
  width: 12px;
  height: 12px;
  border-radius: 3px;
  vertical-align: middle;
}

.grilla {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(110px, 1fr));
  gap: 8px;
}

.slot {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 10px 6px;
  border-radius: 8px;
  border: 1px solid transparent;
  font-size: 16px;
  font-weight: 700;
  cursor: pointer;
}

.slot small {
  font-size: 12px;
  font-weight: 500;
}

.libre,
.dot.libre {
  background: #dcfce7;
  color: #166534;
  border-color: #86efac;
}

.slot.libre:hover {
  background: #bbf7d0;
}

.ocupado,
.dot.ocupado {
  background: #fee2e2;
  color: #991b1b;
  cursor: not-allowed;
}

.pasado,
.dot.pasado {
  background: #f1f5f9;
  color: #94a3b8;
  cursor: not-allowed;
}

.slot.seleccionado,
.dot.seleccionado {
  background: #2563eb;
  color: white;
  border-color: #1d4ed8;
}

.reserva {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin-top: 24px;
  padding: 24px;
  background: #fff;
  border: 1px solid #dbe3ee;
  border-radius: 10px;
  box-shadow: 0 2px 8px #0f172a0d;
}

.reserva h2 {
  margin: 0 0 6px;
  font-size: 20px;
}

.reserva label {
  margin-top: 8px;
}

.resumen {
  display: flex;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 8px;
  padding: 10px 14px;
  background: #eff6ff;
  border-radius: 8px;
}

.reserva button {
  margin-top: 16px;
  padding: 12px;
  color: white;
  background: #16a34a;
  border: none;
  border-radius: 8px;
  font-weight: 700;
  font-size: 15px;
  cursor: pointer;
}

.reserva button:disabled {
  background: #86efac;
  cursor: default;
}

.input-error {
  border-color: #dc2626;
}

.field-error {
  color: #b91c1c;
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

.aviso {
  margin-top: 16px;
  padding: 10px 14px;
  color: #854d0e;
  background: #fef9c3;
  border-radius: 8px;
}

.a-nombre {
  margin: 12px 0 4px;
  color: #334155;
}

.nota-pago {
  margin: 12px 0 0;
  padding: 8px 12px;
  color: #92400e;
  background: #fffbeb;
  border: 1px solid #fcd34d;
  border-radius: 8px;
  font-size: 14px;
}

.enlace-recibo {
  padding: 0;
  color: #1e3a8a;
  background: none;
  border: none;
  font: inherit;
  font-weight: 700;
  text-decoration: underline;
  cursor: pointer;
}
'@

Write-Host "`nListo: 16 archivos escritos." -ForegroundColor Cyan
