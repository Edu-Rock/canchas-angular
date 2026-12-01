# Fase 6 frontend (pagar con Yape, cobro en efectivo y reportes por medio de pago): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase6-frontend.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\package.json")) { Write-Host "No encuentro $base\package.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\app\mercadopago.config.ts' @'
/**
 * Public Key de Mercado Pago (Tus integraciones → la aplicación → Pruebas → Credenciales de prueba).
 * Es PÚBLICA: el SDK la usa en el navegador para generar el token de Yape.
 * El Access Token (secreto) NUNCA va aquí: está solo en el .env del backend (MP_ACCESS_TOKEN).
 *
 * Al pasar a producción se reemplaza por la Public Key de producción.
 */
export const MP_PUBLIC_KEY = 'TEST-b2a39e98-7b83-4d2e-8d85-f16e06eb0348';

/** true mientras se usen credenciales de prueba: muestra la ayuda con los celulares de prueba. */
export const MP_MODO_PRUEBA = MP_PUBLIC_KEY.startsWith('TEST-');
'@

Escribir 'src\app\models\pago.ts' @'
import { Reserva } from './reserva';

/** Cuerpo de POST /api/mis-reservas/{id}/pagar-yape (PagoYapeRequest.java). Solo el token: el monto lo pone el backend. */
export interface PagoYapeRequest {
  token: string;
}

/** Respuesta del pago (PagoResponse.java). */
export interface PagoResponse {
  /** true = pago acreditado: la reserva quedó CONFIRMADA. */
  aprobado: boolean;
  /** status de Mercado Pago: approved, rejected, in_process. */
  estado: string;
  /** status_detail de Mercado Pago (ej. accredited, cc_rejected_call_for_authorize). */
  detalle: string | null;
  /** Explicación en español para mostrar al cliente. */
  mensaje: string;
  idPagoMercadoPago: string | null;
  reserva: Reserva;
}
'@

Escribir 'src\app\models\reserva.ts' @'
/** Valores válidos de estado. Coinciden con el enum EstadoReserva.java del backend. */
export type EstadoReserva = 'PENDIENTE' | 'CONFIRMADA' | 'CANCELADA';

/** Cómo se pagó (MetodoPago.java). null/ausente = todavía no se pagó. */
export type MetodoPago = 'YAPE' | 'EFECTIVO';

/**
 * Lo que devuelve el backend (ReservaResponse.java).
 * Fechas "yyyy-MM-dd" y horas "HH:mm" o "HH:mm:ss" (tal como las envía Spring).
 */
export interface Reserva {
  id: number;
  idCancha: number;
  canchaNombre: string;
  clienteNombre: string;
  clienteTelefono: string | null;
  fechaReserva: string;
  horaInicio: string;
  horaFin: string;
  totalPago: number;
  estadoReserva: EstadoReserva;
  /** Agregado en la fase 6. */
  metodoPago?: MetodoPago | null;
}

/** Lo que se envía en POST/PUT (ReservaRequest.java). El total lo calcula el backend. */
export interface ReservaRequest {
  idCancha: number;
  clienteNombre: string;
  clienteTelefono: string | null;
  fechaReserva: string;
  horaInicio: string;
  horaFin: string;
  estadoReserva?: EstadoReserva;
}

/**
 * Reserva en línea del cliente que entró con Google (ReservaClienteRequest.java → POST /api/mis-reservas).
 * Sin nombre ni estado: el nombre sale de su cuenta y la reserva empieza PENDIENTE.
 */
export interface ReservaClienteRequest {
  idCancha: number;
  clienteTelefono: string | null;
  fechaReserva: string;
  horaInicio: string;
  horaFin: string;
}

/** Intervalo [horaInicio, horaFin) de 1 hora o más. */
export interface Bloque {
  horaInicio: string;
  horaFin: string;
}

/** Respuesta pública de GET /api/reservas/disponibilidad (DisponibilidadResponse.java). */
export interface Disponibilidad {
  idCancha: number;
  canchaNombre: string;
  estadoCancha: string;
  precioHora: number;
  fecha: string;
  horaApertura: string;
  horaCierre: string;
  ocupados: Bloque[];
  libres: Bloque[];
}

/** "18:00:00" → "18:00" (Spring puede enviar las horas con segundos). */
export function hhmm(hora: string): string {
  return hora.slice(0, 5);
}

/** Fecha local de hoy en formato "yyyy-MM-dd" (sin desfase de zona horaria). */
export function hoyISO(): string {
  const d = new Date();
  const mes = String(d.getMonth() + 1).padStart(2, '0');
  const dia = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${mes}-${dia}`;
}
'@

Escribir 'src\app\models\reporte.ts' @'
/** GET /api/reportes/resumen (ReporteResponse.java). Solo administrador. */
export interface Reporte {
  desde: string;
  hasta: string;
  indicadores: Indicadores;
  ingresosPorMes: Mes[];
  porCancha: PorCancha[];
  mapaCalor: MapaCalor;
  clientesFrecuentes: ClienteFrecuente[];
  /** Agregado en la fase 6: Yape vs efectivo vs por cobrar. */
  porMetodo?: PorMetodo[];
}

/** metodo: YAPE, EFECTIVO (en el recinto o confirmada por el admin) o POR_COBRAR (pendiente sin pago). */
export interface PorMetodo {
  metodo: 'YAPE' | 'EFECTIVO' | 'POR_COBRAR';
  reservas: number;
  ingresos: number;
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

Escribir 'src\app\services\yape.service.ts' @'
import { Injectable } from '@angular/core';
import { MP_PUBLIC_KEY } from '../mercadopago.config';

/** Parte del SDK de Mercado Pago (MercadoPago.js v2) que usamos. Tipado propio, sin `any`. */
interface TokenYape {
  id: string;
}

interface InstanciaMercadoPago {
  yape(opciones: { otp: string; phoneNumber: string }): { create(): Promise<TokenYape> };
}

type ConstructorMercadoPago = new (publicKey: string, opciones?: { locale?: string }) => InstanciaMercadoPago;

interface VentanaConMercadoPago {
  MercadoPago?: ConstructorMercadoPago;
}

const URL_SDK = 'https://sdk.mercadopago.com/js/v2';

/**
 * Genera el token de Yape en el navegador con el SDK oficial de Mercado Pago:
 * celular + código de aprobación (OTP) → token de UN SOLO USO.
 * El celular y el OTP no se envían a nuestro backend; solo el token.
 */
@Injectable({
  providedIn: 'root'
})
export class YapeService {
  private sdk: Promise<InstanciaMercadoPago> | null = null;

  async crearToken(celular: string, otp: string): Promise<string> {
    const mp = await this.cargarSdk();
    const resultado = await mp.yape({ otp, phoneNumber: celular }).create();
    if (!resultado?.id) {
      throw new Error('Mercado Pago no devolvió el token de Yape');
    }
    return resultado.id;
  }

  private cargarSdk(): Promise<InstanciaMercadoPago> {
    if (this.sdk) return this.sdk;

    this.sdk = new Promise<InstanciaMercadoPago>((resolver, rechazar) => {
      const crear = (): void => {
        const Constructor = (globalThis as unknown as VentanaConMercadoPago).MercadoPago;
        if (Constructor) {
          resolver(new Constructor(MP_PUBLIC_KEY, { locale: 'es-PE' }));
        } else {
          rechazar(new Error('El SDK de Mercado Pago no está disponible'));
        }
      };
      if ((globalThis as unknown as VentanaConMercadoPago).MercadoPago) {
        crear();
        return;
      }
      const script = document.createElement('script');
      script.src = URL_SDK;
      script.async = true;
      script.onload = crear;
      script.onerror = () => {
        this.sdk = null;
        rechazar(new Error('No se pudo cargar Mercado Pago (¿sin Internet?)'));
      };
      document.head.appendChild(script);
    });
    return this.sdk;
  }
}
'@

Escribir 'src\app\services\mis-reservas.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Reserva, ReservaClienteRequest } from '../models/reserva';
import { PagoResponse } from '../models/pago';

/**
 * Reservas del cliente que entró con Google. El backend lo identifica por su token:
 * nunca se envía el correo ni el nombre desde aquí.
 */
@Injectable({
  providedIn: 'root'
})
export class MisReservasService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/mis-reservas`;

  /** GET /api/mis-reservas → solo las reservas de la sesión (más recientes primero). */
  listar(): Observable<Reserva[]> {
    return this.http.get<Reserva[]>(this.apiUrl);
  }

  /** POST /api/mis-reservas → 201 con la reserva PENDIENTE. 409 si el horario ya está ocupado. */
  crear(reserva: ReservaClienteRequest): Observable<Reserva> {
    return this.http.post<Reserva>(this.apiUrl, reserva);
  }

  /** PATCH /api/mis-reservas/{id}/cancelar → 409 si ya empezó o ya estaba cancelada. */
  cancelar(id: number): Observable<Reserva> {
    return this.http.patch<Reserva>(`${this.apiUrl}/${id}/cancelar`, {});
  }

  /**
   * POST /api/mis-reservas/{id}/pagar-yape con el token de Yape (no el celular ni el OTP).
   * Responde 200 aunque el pago sea rechazado: revisar `aprobado`. 409 si ya estaba pagada o ya empezó.
   */
  pagarConYape(id: number, token: string): Observable<PagoResponse> {
    return this.http.post<PagoResponse>(`${this.apiUrl}/${id}/pagar-yape`, { token });
  }
}
'@

Escribir 'src\app\services\mis-reservas.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { MisReservasService } from './mis-reservas.service';

describe('MisReservasService', () => {
  let service: MisReservasService;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/mis-reservas';

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    service = TestBed.inject(MisReservasService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('crear hace POST sin nombre ni estado (los pone el backend)', () => {
    const pedido = { idCancha: 1, clienteTelefono: null, fechaReserva: '2099-01-01', horaInicio: '18:00', horaFin: '19:00' };
    service.crear(pedido).subscribe();
    const req = httpMock.expectOne(URL);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual(pedido);
    req.flush({});
  });

  it('cancelar hace PATCH a /{id}/cancelar', () => {
    service.cancelar(7).subscribe();
    const req = httpMock.expectOne(`${URL}/7/cancelar`);
    expect(req.request.method).toBe('PATCH');
    req.flush({});
  });

  it('pagarConYape envía solo el token (el monto lo calcula el backend)', () => {
    service.pagarConYape(5, 'tok-yape').subscribe();
    const req = httpMock.expectOne(`${URL}/5/pagar-yape`);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ token: 'tok-yape' });
    req.flush({});
  });
});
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

  /** POST /api/reservas/{id}/pago-efectivo → la reserva queda CONFIRMADA con metodoPago EFECTIVO. Solo ADMIN. */
  registrarPagoEfectivo(id: number): Observable<Reserva> {
    return this.http.post<Reserva>(`${this.apiUrl}/${id}/pago-efectivo`, {});
  }

  /** DELETE /api/reservas/{id} → 204. Requiere JWT. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}
'@

Escribir 'src\app\components\pago-yape\pago-yape.ts' @'
import { Component, inject, input, output, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { HttpErrorResponse } from '@angular/common/http';
import { YapeService } from '../../services/yape.service';
import { MisReservasService } from '../../services/mis-reservas.service';
import { ToastService } from '../../services/toast.service';
import { Reserva, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { MP_MODO_PRUEBA } from '../../mercadopago.config';

/**
 * Formulario "Pagar con Yape" de una reserva PENDIENTE del cliente.
 * 1) Celular + código de aprobación (OTP de la app Yape) → token con el SDK de Mercado Pago.
 * 2) POST /api/mis-reservas/{id}/pagar-yape con el token → el backend cobra el monto de la reserva.
 */
@Component({
  selector: 'app-pago-yape',
  standalone: true,
  imports: [ReactiveFormsModule],
  templateUrl: './pago-yape.html',
  styleUrl: './pago-yape.css'
})
export class PagoYape {
  private readonly fb = inject(FormBuilder);
  private readonly yape = inject(YapeService);
  private readonly misReservas = inject(MisReservasService);
  private readonly toast = inject(ToastService);

  readonly reserva = input.required<Reserva>();
  /** Se emite con la reserva CONFIRMADA cuando el pago es aprobado. */
  readonly pagada = output<Reserva>();
  readonly cerrar = output<void>();

  readonly modoPrueba = MP_MODO_PRUEBA;
  readonly procesando = signal(false);
  readonly paso = signal<'' | 'token' | 'cobro'>('');
  readonly rechazo = signal('');

  readonly form = this.fb.nonNullable.group({
    celular: ['', [Validators.required, Validators.pattern(/^9\d{8}$|^1{8}\d$/)]],
    otp: ['', [Validators.required, Validators.pattern(/^\d{6}$/)]]
  });

  protected readonly hhmm = hhmm;

  async pagar(): Promise<void> {
    if (this.form.invalid || this.procesando()) {
      this.form.markAllAsTouched();
      return;
    }
    const { celular, otp } = this.form.getRawValue();
    this.procesando.set(true);
    this.rechazo.set('');

    let token: string;
    try {
      this.paso.set('token');
      token = await this.yape.crearToken(celular, otp);
    } catch {
      this.terminar('No se pudo validar tu Yape. Revisa el celular y genera un código de aprobación nuevo.');
      return;
    }

    this.paso.set('cobro');
    this.misReservas.pagarConYape(this.reserva().id, token).subscribe({
      next: (respuesta) => {
        if (respuesta.aprobado) {
          this.procesando.set(false);
          this.paso.set('');
          this.toast.exito(`Reserva #${respuesta.reserva.id} pagada con Yape`, respuesta.mensaje);
          this.pagada.emit(respuesta.reserva);
        } else {
          // El OTP es de un solo uso: para reintentar hay que generar otro en la app
          this.form.controls.otp.reset('');
          this.terminar(respuesta.mensaje);
        }
      },
      error: (err: HttpErrorResponse) => this.terminar(mensajeDeError(err, 'No se pudo procesar el pago.'))
    });
  }

  invalido(campo: 'celular' | 'otp'): boolean {
    const control = this.form.controls[campo];
    return control.invalid && control.touched;
  }

  private terminar(mensaje: string): void {
    this.procesando.set(false);
    this.paso.set('');
    this.rechazo.set(mensaje);
  }
}
'@

Escribir 'src\app\components\pago-yape\pago-yape.html' @'
<div class="yape">
  <div class="cabecera">
    <span class="logo">yape</span>
    <div>
      <strong>Pagar S/ {{ reserva().totalPago }} con Yape</strong>
      <small>{{ reserva().canchaNombre }} · {{ reserva().fechaReserva }} · {{ hhmm(reserva().horaInicio) }}–{{ hhmm(reserva().horaFin) }}</small>
    </div>
    <button type="button" class="cerrar" aria-label="Cerrar" [disabled]="procesando()" (click)="cerrar.emit()">✕</button>
  </div>

  <form [formGroup]="form" (ngSubmit)="pagar()" novalidate>
    <label for="celular">Celular de Yape</label>
    <input id="celular" type="tel" inputmode="numeric" maxlength="9" formControlName="celular"
           placeholder="987654321" autocomplete="tel-national" [class.input-error]="invalido('celular')" />
    @if (invalido('celular')) {
      <small class="field-error">Ingresa los 9 dígitos de tu celular.</small>
    }

    <label for="otp">Código de aprobación</label>
    <input id="otp" type="text" inputmode="numeric" maxlength="6" formControlName="otp"
           placeholder="6 dígitos" autocomplete="one-time-code" [class.input-error]="invalido('otp')" />
    @if (invalido('otp')) {
      <small class="field-error">El código tiene 6 dígitos.</small>
    }
    <small class="ayuda">Lo encuentras en tu app Yape → menú → <strong>Código de aprobación</strong>. Dura pocos minutos.</small>

    @if (rechazo()) {
      <p class="rechazo">{{ rechazo() }}</p>
    }

    <button type="submit" class="pagar" [disabled]="procesando()">
      @switch (paso()) {
        @case ('token') { Validando tu Yape... }
        @case ('cobro') { Procesando el pago... }
        @default { Pagar S/ {{ reserva().totalPago }} }
      }
    </button>
  </form>

  @if (modoPrueba) {
    <p class="prueba">
      🧪 <strong>Modo prueba</strong> (no se cobra dinero real): código <code>123456</code>;
      celular <code>111111111</code> = aprobado, <code>111111112</code> a <code>111111118</code> = rechazos.
    </p>
  }
</div>
'@

Escribir 'src\app\components\pago-yape\pago-yape.css' @'
.yape {
  margin-top: 12px;
  padding: 16px;
  background: #faf5ff;
  border: 1px solid #d8b4fe;
  border-radius: 12px;
  color: #1f2937;
}

.cabecera {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 12px;
}

.cabecera div {
  display: flex;
  flex-direction: column;
  flex: 1;
}

.cabecera small {
  color: #6b21a8;
}

.logo {
  padding: 6px 10px;
  color: white;
  background: #742284;
  border-radius: 10px;
  font-weight: 800;
  font-style: italic;
  letter-spacing: 0.02em;
}

.cerrar {
  padding: 4px 8px;
  color: #6b21a8;
  background: transparent;
  border: none;
  font-size: 16px;
  cursor: pointer;
}

form {
  display: flex;
  flex-direction: column;
  gap: 6px;
}

label {
  font-weight: 600;
  margin-top: 4px;
}

input {
  padding: 10px 12px;
  border: 1px solid #c4b5fd;
  border-radius: 8px;
  font-size: 16px;
  letter-spacing: 0.08em;
}

input:focus {
  outline: 2px solid #d8b4fe;
  border-color: #742284;
}

.input-error {
  border-color: #dc2626;
}

.field-error {
  color: #b91c1c;
}

.ayuda {
  color: #64748b;
}

.rechazo {
  margin: 6px 0 0;
  padding: 10px 12px;
  color: #991b1b;
  background: #fee2e2;
  border-radius: 8px;
  font-weight: 600;
}

.pagar {
  margin-top: 10px;
  padding: 12px;
  color: white;
  background: #742284;
  border: none;
  border-radius: 8px;
  font-size: 15px;
  font-weight: 700;
  cursor: pointer;
}

.pagar:disabled {
  opacity: 0.7;
  cursor: default;
}

.prueba {
  margin: 12px 0 0;
  padding: 8px 10px;
  background: #fff;
  border: 1px dashed #c4b5fd;
  border-radius: 8px;
  font-size: 13px;
  color: #475569;
}

code {
  padding: 1px 4px;
  background: #f1f5f9;
  border-radius: 4px;
}
'@

Escribir 'src\app\components\pago-yape\pago-yape.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { PagoYape } from './pago-yape';
import { YapeService } from '../../services/yape.service';
import { Reserva } from '../../models/reserva';

describe('PagoYape', () => {
  let fixture: ComponentFixture<PagoYape>;
  let component: PagoYape;
  let httpMock: HttpTestingController;
  const crearToken = vi.fn<(celular: string, otp: string) => Promise<string>>();
  const URL = 'http://localhost:8080/api/mis-reservas/7/pagar-yape';

  const reserva: Reserva = {
    id: 7, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana', clienteTelefono: null,
    fechaReserva: '2099-01-01', horaInicio: '18:00:00', horaFin: '19:00:00', totalPago: 80,
    estadoReserva: 'PENDIENTE', metodoPago: null
  };

  beforeEach(async () => {
    crearToken.mockReset();
    await TestBed.configureTestingModule({
      imports: [PagoYape],
      providers: [provideHttpClient(), provideHttpClientTesting(), { provide: YapeService, useValue: { crearToken } }]
    }).compileComponents();
    fixture = TestBed.createComponent(PagoYape);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('reserva', reserva);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('no pide token si el celular o el código no son válidos', async () => {
    component.form.setValue({ celular: '12', otp: '1' });
    await component.pagar();
    expect(crearToken).not.toHaveBeenCalled();
  });

  it('aprobado: envía solo el token y avisa con la reserva confirmada', async () => {
    crearToken.mockResolvedValue('tok-123');
    const pagada = vi.fn();
    component.pagada.subscribe(pagada);
    component.form.setValue({ celular: '111111111', otp: '123456' });

    await component.pagar();
    expect(crearToken).toHaveBeenCalledWith('111111111', '123456');
    const req = httpMock.expectOne(URL);
    expect(req.request.body).toEqual({ token: 'tok-123' });
    req.flush({ aprobado: true, estado: 'approved', detalle: 'accredited', mensaje: '¡Pago aprobado!',
      idPagoMercadoPago: '1', reserva: { ...reserva, estadoReserva: 'CONFIRMADA', metodoPago: 'YAPE' } });

    expect(pagada).toHaveBeenCalledWith(expect.objectContaining({ metodoPago: 'YAPE' }));
  });

  it('rechazado: muestra el motivo y limpia el código para generar otro', async () => {
    crearToken.mockResolvedValue('tok-456');
    component.form.setValue({ celular: '111111112', otp: '123456' });

    await component.pagar();
    httpMock.expectOne(URL).flush({ aprobado: false, estado: 'rejected', detalle: 'cc_rejected_call_for_authorize',
      mensaje: 'Yape no autorizó el pago.', idPagoMercadoPago: '2', reserva });
    await fixture.whenStable();

    expect(component.rechazo()).toBe('Yape no autorizó el pago.');
    expect(component.form.controls.otp.value).toBe('');
    expect((fixture.nativeElement as HTMLElement).querySelector('.rechazo')?.textContent).toContain('no autorizó');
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

/**
 * "Mis reservas" del cliente que entró con Google.
 * Próximas arriba (con botón Cancelar si aún no empiezan) e historial abajo.
 */
@Component({
  selector: 'app-mis-reservas',
  standalone: true,
  imports: [RouterLink, PagoYape],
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

  afterEach(() => httpMock.verify());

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
  imports: [ReactiveFormsModule, RouterLink, PagoYape],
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
      }
      @if (auth.esCliente()) {
        · <a routerLink="/mis-reservas">Ver mis reservas</a>
      }
    </p>
    @if (pagoAbierto() && auth.esCliente() && r.estadoReserva === 'PENDIENTE' && !r.metodoPago) {
      <app-pago-yape [reserva]="r" (pagada)="alPagar($event)" (cerrar)="pagoAbierto.set(false)" />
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

Escribir 'src\app\components\admin-reservas\admin-reservas.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { ReservaService } from '../../services/reserva.service';
import { EstadoReserva, Reserva, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/**
 * Listado de reservas (solo ADMIN): cancelar o reactivar (PATCH de estado), registrar el cobro en efectivo
 * de las pendientes y eliminar con confirmación. La columna "Pago" muestra si se pagó con Yape o en el recinto.
 */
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
</section>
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

.pago {
  font-size: 13px;
  font-weight: 700;
}

.pago-yape {
  color: #742284;
}

.pago-efectivo {
  color: #166534;
}

.pago-por-cobrar {
  color: #b45309;
}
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

  it('cobrar en efectivo una reserva pendiente la deja CONFIRMADA', () => {
    component.reservas.set([{ ...reserva, estadoReserva: 'PENDIENTE', metodoPago: null }]);
    expect(component.pago(component.reservas()[0])).toBe('Por cobrar');

    component.cobrarEfectivo(component.reservas()[0]);
    const req = httpMock.expectOne(`${url}/4/pago-efectivo`);
    expect(req.request.method).toBe('POST');
    req.flush({ ...reserva, estadoReserva: 'CONFIRMADA', metodoPago: 'EFECTIVO' });

    expect(component.reservas()[0].estadoReserva).toBe('CONFIRMADA');
    expect(component.pago(component.reservas()[0])).toBe('Efectivo');
  });
});
'@

Escribir 'src\app\components\admin-reportes\admin-reportes.ts' @'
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
  /** Fase 6: participación de cada medio de pago en los ingresos (Yape, efectivo, por cobrar). */
  readonly porMetodo = computed(() => {
    const lista = this.reporte()?.porMetodo ?? [];
    const total = lista.reduce((suma, m) => suma + m.ingresos, 0);
    return lista.map((m) => ({ ...m, porcentaje: total > 0 ? Math.round((m.ingresos / total) * 1000) / 10 : 0 }));
  });

  nombreMetodo(metodo: string): string {
    switch (metodo) {
      case 'YAPE':
        return 'Yape (en línea)';
      case 'EFECTIVO':
        return 'Efectivo / en el recinto';
      default:
        return 'Por cobrar';
    }
  }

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

Escribir 'src\app\components\admin-reportes\admin-reportes.html' @'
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

      <!-- Medios de pago (fase 6) -->
      @if (porMetodo().length > 0) {
        <article class="panel">
          <h2>Ingresos por medio de pago</h2>
          <ul class="metodos">
            @for (m of porMetodo(); track m.metodo) {
              <li>
                <div class="fila"><strong>{{ nombreMetodo(m.metodo) }}</strong><span>{{ soles(m.ingresos) }}</span></div>
                <div class="barra-h" [class]="'metodo-' + m.metodo.toLowerCase()"><span [style.width.%]="m.porcentaje"></span></div>
                <small>{{ m.reservas }} reservas · {{ m.porcentaje }} % de los ingresos</small>
              </li>
            }
          </ul>
        </article>
      }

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

Escribir 'src\app\components\admin-reportes\admin-reportes.css' @'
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

/* Medios de pago (fase 6) */
.metodos { list-style: none; margin: 0; padding: 0; display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 14px 24px; }
.metodo-yape span { background: #742284; }
.metodo-efectivo span { background: #16a34a; }
.metodo-por_cobrar span { background: #f59e0b; }
'@

Escribir 'src\app\components\admin-reportes\admin-reportes.spec.ts' @'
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

  it('separa los ingresos por medio de pago con su porcentaje', async () => {
    httpMock.expectOne((r) => r.url === url).flush({
      ...reporte,
      porMetodo: [
        { metodo: 'YAPE', reservas: 6, ingresos: 600 },
        { metodo: 'EFECTIVO', reservas: 4, ingresos: 300 },
        { metodo: 'POR_COBRAR', reservas: 2, ingresos: 100 }
      ]
    });
    await fixture.whenStable();

    expect(component.porMetodo().map((m) => m.porcentaje)).toEqual([60, 30, 10]);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Yape (en línea)');
  });
});
'@

Write-Host "`nListo: 26 archivos escritos." -ForegroundColor Cyan
