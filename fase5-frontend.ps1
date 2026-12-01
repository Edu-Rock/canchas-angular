# Fase 5 frontend (login con Google, Mis reservas y roles): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase5-frontend.ps1
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\package.json")) { Write-Host "No encuentro $base\package.json" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'src\app\google.config.ts' @'
/**
 * ID de cliente OAuth de Google (Google Cloud → Google Auth Platform → Clientes → canchas-angular).
 * NO es un secreto: Google lo exige en el navegador para mostrar el botón "Continuar con Google".
 * El "secreto del cliente" NUNCA va en el frontend (y este proyecto no lo usa).
 *
 * Orígenes autorizados configurados en Google: http://localhost y http://localhost:4200.
 * Al desplegar en Render hay que agregar también la URL del frontend (https://...onrender.com).
 */
export const GOOGLE_CLIENT_ID = '385753730469-2olgoq86lmc3o1jeh40bap9np34cr78a.apps.googleusercontent.com';
'@

Escribir 'src\app\models\auth.ts' @'
/** Cuerpo de POST /api/auth/login. Tiene la misma forma que LoginRequest.java. */
export interface LoginRequest {
  username: string;
  password: string;
}

/** Cuerpo de POST /api/auth/google (GoogleLoginRequest.java): el "credential" del botón de Google. */
export interface GoogleLoginRequest {
  idToken: string;
}

/** Roles del sistema. Coinciden con el enum Rol.java del backend. */
export type Rol = 'CLIENTE' | 'ADMIN';

/**
 * Respuesta de POST /api/auth/login y /api/auth/google (TokenResponse.java).
 * rol, nombre, email y foto se agregaron en la fase 5 (por eso son opcionales).
 */
export interface TokenResponse {
  token: string;
  tipo: string;
  expiraEnSegundos: number;
  rol?: Rol;
  nombre?: string;
  email?: string | null;
  foto?: string | null;
}

/** Datos de la persona con sesión iniciada (se muestran en el menú). */
export interface UsuarioSesion {
  rol: Rol;
  nombre: string;
  email: string | null;
  foto: string | null;
}
'@

Escribir 'src\app\models\reserva.ts' @'
/** Valores válidos de estado. Coinciden con el enum EstadoReserva.java del backend. */
export type EstadoReserva = 'PENDIENTE' | 'CONFIRMADA' | 'CANCELADA';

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

Escribir 'src\app\services\auth.service.ts' @'
import { Injectable, computed, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, tap } from 'rxjs';
import { API_URL } from '../api.config';
import { LoginRequest, Rol, TokenResponse, UsuarioSesion } from '../models/auth';

const CLAVE_TOKEN = 'canchas_token';
const CLAVE_EXPIRA = 'canchas_token_expira';
const CLAVE_USUARIO = 'canchas_usuario';

@Injectable({
  providedIn: 'root'
})
export class AuthService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/auth`;

  /** Token actual (null si no hay sesión). Se recupera de localStorage al recargar la página. */
  private readonly token = signal<string | null>(this.leerTokenGuardado());

  /** Nombre, foto y rol de quien inició sesión (null si no hay sesión). */
  readonly usuario = signal<UsuarioSesion | null>(this.token() ? this.leerUsuarioGuardado() : null);

  /** true si hay una sesión válida. Úsalo en las plantillas: auth.autenticado() */
  readonly autenticado = computed(() => this.token() !== null);

  /** true si la sesión es de un administrador (usuario/clave o Gmail listado en ADMIN_EMAILS). */
  readonly esAdmin = computed(() => this.autenticado() && this.usuario()?.rol === 'ADMIN');

  /** true si la sesión es de un cliente que entró con Google. */
  readonly esCliente = computed(() => this.autenticado() && this.usuario()?.rol === 'CLIENTE');

  /** POST /api/auth/login (administrador). Si sale bien, guarda el token y su fecha de expiración. */
  login(credenciales: LoginRequest): Observable<TokenResponse> {
    return this.http.post<TokenResponse>(`${this.apiUrl}/login`, credenciales).pipe(
      tap((respuesta) => this.guardarSesion(respuesta))
    );
  }

  /** POST /api/auth/google con el ID token del botón de Google → nuestro JWT (CLIENTE o ADMIN). */
  loginConGoogle(idToken: string): Observable<TokenResponse> {
    return this.http.post<TokenResponse>(`${this.apiUrl}/google`, { idToken }).pipe(
      tap((respuesta) => this.guardarSesion(respuesta))
    );
  }

  logout(): void {
    localStorage.removeItem(CLAVE_TOKEN);
    localStorage.removeItem(CLAVE_EXPIRA);
    localStorage.removeItem(CLAVE_USUARIO);
    this.token.set(null);
    this.usuario.set(null);
  }

  /** Devuelve el token si sigue vigente; si ya expiró, cierra la sesión y devuelve null. */
  obtenerToken(): string | null {
    const actual = this.token();
    if (actual && this.expirado()) {
      this.logout();
      return null;
    }
    return actual;
  }

  private guardarSesion(respuesta: TokenResponse): void {
    const expiraEn = Date.now() + respuesta.expiraEnSegundos * 1000;
    // El login con usuario y clave solo existe para el administrador: si el backend no envía rol, es ADMIN.
    const usuario: UsuarioSesion = {
      rol: respuesta.rol ?? 'ADMIN',
      nombre: respuesta.nombre ?? 'Administrador',
      email: respuesta.email ?? null,
      foto: respuesta.foto ?? null
    };
    localStorage.setItem(CLAVE_TOKEN, respuesta.token);
    localStorage.setItem(CLAVE_EXPIRA, String(expiraEn));
    localStorage.setItem(CLAVE_USUARIO, JSON.stringify(usuario));
    this.token.set(respuesta.token);
    this.usuario.set(usuario);
  }

  private leerTokenGuardado(): string | null {
    const guardado = localStorage.getItem(CLAVE_TOKEN);
    if (!guardado || this.expirado()) {
      localStorage.removeItem(CLAVE_TOKEN);
      localStorage.removeItem(CLAVE_EXPIRA);
      localStorage.removeItem(CLAVE_USUARIO);
      return null;
    }
    return guardado;
  }

  /** Sesiones anteriores a la fase 5 no guardaban el usuario: eran del administrador. */
  private leerUsuarioGuardado(): UsuarioSesion {
    const porDefecto: UsuarioSesion = { rol: 'ADMIN', nombre: 'Administrador', email: null, foto: null };
    const texto = localStorage.getItem(CLAVE_USUARIO);
    if (!texto) return porDefecto;
    try {
      const dato = JSON.parse(texto) as Partial<UsuarioSesion>;
      const rol: Rol = dato.rol === 'CLIENTE' ? 'CLIENTE' : 'ADMIN';
      return {
        rol,
        nombre: typeof dato.nombre === 'string' ? dato.nombre : porDefecto.nombre,
        email: typeof dato.email === 'string' ? dato.email : null,
        foto: typeof dato.foto === 'string' ? dato.foto : null
      };
    } catch {
      return porDefecto;
    }
  }

  private expirado(): boolean {
    const expiraEn = Number(localStorage.getItem(CLAVE_EXPIRA));
    return !expiraEn || Date.now() >= expiraEn;
  }
}
'@

Escribir 'src\app\services\auth.service.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AuthService } from './auth.service';
import { TokenResponse } from '../models/auth';

describe('AuthService', () => {
  let service: AuthService;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    service = TestBed.inject(AuthService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('empieza sin sesión', () => {
    expect(service.autenticado()).toBe(false);
    expect(service.obtenerToken()).toBeNull();
  });

  it('login guarda el token y marca la sesión como iniciada', () => {
    const respuesta: TokenResponse = { token: 'abc.def.ghi', tipo: 'Bearer', expiraEnSegundos: 7200 };

    service.login({ username: 'admin', password: 'clave' }).subscribe();
    const req = httpMock.expectOne('http://localhost:8080/api/auth/login');
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ username: 'admin', password: 'clave' });
    req.flush(respuesta);

    expect(service.autenticado()).toBe(true);
    expect(service.obtenerToken()).toBe('abc.def.ghi');
  });

  it('logout borra la sesión', () => {
    service.login({ username: 'admin', password: 'clave' }).subscribe();
    httpMock.expectOne('http://localhost:8080/api/auth/login')
      .flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 60 });

    service.logout();

    expect(service.autenticado()).toBe(false);
    expect(localStorage.getItem('canchas_token')).toBeNull();
  });

  it('login con usuario y clave queda como ADMIN aunque el backend no envíe rol', () => {
    service.login({ username: 'admin', password: 'clave' }).subscribe();
    httpMock.expectOne('http://localhost:8080/api/auth/login')
      .flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 60 });

    expect(service.esAdmin()).toBe(true);
    expect(service.usuario()?.nombre).toBe('Administrador');
  });

  it('loginConGoogle envía el ID token y guarda nombre, foto y rol CLIENTE', () => {
    service.loginConGoogle('id-token-google').subscribe();
    const req = httpMock.expectOne('http://localhost:8080/api/auth/google');
    expect(req.request.body).toEqual({ idToken: 'id-token-google' });
    req.flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol: 'CLIENTE', nombre: 'Ana Pérez',
      email: 'ana@gmail.com', foto: 'https://foto' });

    expect(service.esCliente()).toBe(true);
    expect(service.esAdmin()).toBe(false);
    expect(service.usuario()).toEqual({ rol: 'CLIENTE', nombre: 'Ana Pérez', email: 'ana@gmail.com', foto: 'https://foto' });
    expect(JSON.parse(localStorage.getItem('canchas_usuario') ?? '{}').rol).toBe('CLIENTE');
  });
});
'@

Escribir 'src\app\services\google-identity.service.ts' @'
import { Injectable } from '@angular/core';
import { GOOGLE_CLIENT_ID } from '../google.config';

/** Respuesta que entrega Google al elegir la cuenta: "credential" es el ID token (un JWT firmado por Google). */
export interface RespuestaGoogle {
  credential: string;
}

/** Parte de la librería Google Identity Services que usamos (tipado propio, sin `any`). */
interface GoogleAccountsId {
  initialize(config: {
    client_id: string;
    callback: (respuesta: RespuestaGoogle) => void;
    auto_select?: boolean;
    cancel_on_tap_outside?: boolean;
  }): void;
  renderButton(
    elemento: HTMLElement,
    opciones: {
      type?: 'standard' | 'icon';
      theme?: 'outline' | 'filled_blue' | 'filled_black';
      size?: 'large' | 'medium' | 'small';
      text?: 'signin_with' | 'signup_with' | 'continue_with' | 'signin';
      shape?: 'rectangular' | 'pill';
      width?: number;
      locale?: string;
    }
  ): void;
  disableAutoSelect(): void;
}

interface VentanaConGoogle {
  google?: { accounts?: { id?: GoogleAccountsId } };
}

const URL_SCRIPT = 'https://accounts.google.com/gsi/client';

/**
 * Carga (una sola vez) el script oficial de Google y dibuja el botón "Continuar con Google".
 * No usamos el "secreto del cliente": el navegador solo recibe un ID token que el backend verifica.
 */
@Injectable({
  providedIn: 'root'
})
export class GoogleIdentityService {
  private carga: Promise<GoogleAccountsId> | null = null;

  /** Dibuja el botón dentro de `elemento`. `alElegirCuenta` recibe el ID token. */
  async mostrarBoton(elemento: HTMLElement, alElegirCuenta: (idToken: string) => void): Promise<void> {
    const api = await this.cargar();
    api.initialize({
      client_id: GOOGLE_CLIENT_ID,
      callback: (respuesta) => alElegirCuenta(respuesta.credential),
      auto_select: false,
      cancel_on_tap_outside: true
    });
    api.renderButton(elemento, {
      type: 'standard',
      theme: 'outline',
      size: 'large',
      text: 'continue_with',
      shape: 'pill',
      width: 300,
      locale: 'es'
    });
  }

  /** Al cerrar sesión: que Google no vuelva a entrar solo con la misma cuenta. */
  olvidarCuenta(): void {
    this.api()?.disableAutoSelect();
  }

  private api(): GoogleAccountsId | undefined {
    return (globalThis as unknown as VentanaConGoogle).google?.accounts?.id;
  }

  private cargar(): Promise<GoogleAccountsId> {
    const yaCargado = this.api();
    if (yaCargado) return Promise.resolve(yaCargado);
    if (this.carga) return this.carga;

    this.carga = new Promise<GoogleAccountsId>((resolver, rechazar) => {
      const script = document.createElement('script');
      script.src = URL_SCRIPT;
      script.async = true;
      script.defer = true;
      script.onload = () => {
        const api = this.api();
        if (api) {
          resolver(api);
        } else {
          rechazar(new Error('Google Identity Services no está disponible'));
        }
      };
      script.onerror = () => {
        this.carga = null;
        rechazar(new Error('No se pudo cargar el botón de Google (¿sin Internet?)'));
      };
      document.head.appendChild(script);
    });
    return this.carga;
  }
}
'@

Escribir 'src\app\services\mis-reservas.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Reserva, ReservaClienteRequest } from '../models/reserva';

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
});
'@

Escribir 'src\app\guards\admin.guard.ts' @'
import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from '../services/auth.service';
import { ToastService } from '../services/toast.service';

/**
 * Protege las páginas de administración (/admin/...).
 * - Sin sesión → /login?returnUrl=<página pedida>.
 * - Con sesión de CLIENTE → vuelve al inicio con un aviso (el backend igual respondería 403).
 */
export const adminGuard: CanActivateFn = (_route, state) => {
  const auth = inject(AuthService);
  const router = inject(Router);

  if (!auth.obtenerToken()) {
    return router.createUrlTree(['/login'], { queryParams: { returnUrl: state.url } });
  }
  if (auth.esAdmin()) {
    return true;
  }
  inject(ToastService).advertencia('Solo para administradores', 'Tu cuenta puede reservar y ver "Mis reservas".');
  return router.createUrlTree(['/mis-reservas']);
};
'@

Escribir 'src\app\guards\admin.guard.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRouteSnapshot, RouterStateSnapshot, UrlTree, provideRouter } from '@angular/router';
import { adminGuard } from './admin.guard';
import { AuthService } from '../services/auth.service';
import { TokenResponse } from '../models/auth';

describe('adminGuard', () => {
  const API = 'http://localhost:8080/api';

  const ejecutar = (url: string) =>
    TestBed.runInInjectionContext(() =>
      adminGuard({} as ActivatedRouteSnapshot, { url } as RouterStateSnapshot)
    );

  function entrarConGoogle(rol: 'CLIENTE' | 'ADMIN'): void {
    TestBed.inject(AuthService).loginConGoogle('id-token-google').subscribe();
    const respuesta: TokenResponse = {
      token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol, nombre: 'Ana', email: 'ana@gmail.com', foto: null
    };
    TestBed.inject(HttpTestingController).expectOne(`${API}/auth/google`).flush(respuesta);
  }

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    });
  });

  afterEach(() => localStorage.clear());

  it('sin sesión redirige a /login con returnUrl', () => {
    const resultado = ejecutar('/admin/reportes');
    expect((resultado as UrlTree).toString()).toBe('/login?returnUrl=%2Fadmin%2Freportes');
  });

  it('un CLIENTE no entra: va a Mis reservas', () => {
    entrarConGoogle('CLIENTE');
    const resultado = ejecutar('/admin');
    expect(resultado instanceof UrlTree).toBe(true);
    expect((resultado as UrlTree).toString()).toBe('/mis-reservas');
  });

  it('un Gmail ADMIN sí entra', () => {
    entrarConGoogle('ADMIN');
    expect(ejecutar('/admin')).toBe(true);
  });
});
'@

Escribir 'src\app\interceptors\auth.interceptor.ts' @'
import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { catchError, throwError } from 'rxjs';
import { API_URL } from '../api.config';
import { AuthService } from '../services/auth.service';
import { ToastService } from '../services/toast.service';

/**
 * 1) Agrega "Authorization: Bearer <token>" a las peticiones hacia nuestra API.
 * 2) Si la API responde 401 (token vencido o inválido), cierra la sesión y manda al login.
 * 3) Si responde 403 (la cuenta no tiene permiso, p. ej. un CLIENTE en una ruta de ADMIN), avisa con un toast.
 * No toca /api/auth/login (ahí todavía no hay token y su 401 lo maneja el formulario).
 */
export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const auth = inject(AuthService);
  const router = inject(Router);
  const toast = inject(ToastService);

  const esNuestraApi = req.url.startsWith(API_URL);
  const esLogin = req.url.startsWith(`${API_URL}/auth/`);
  const token = esNuestraApi && !esLogin ? auth.obtenerToken() : null;

  const peticion = token
    ? req.clone({ setHeaders: { Authorization: `Bearer ${token}` } })
    : req;

  return next(peticion).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse && error.status === 0 && esNuestraApi) {
        toast.error('Sin conexión con el servidor', 'Verifica que el backend esté encendido e intenta de nuevo.');
      }
      if (error instanceof HttpErrorResponse && error.status === 401 && esNuestraApi && !esLogin) {
        auth.logout();
        toast.advertencia('Tu sesión expiró', 'Inicia sesión de nuevo para continuar.');
        router.navigate(['/login'], { queryParams: { returnUrl: router.url } });
      }
      if (error instanceof HttpErrorResponse && error.status === 403 && esNuestraApi) {
        toast.advertencia('No tienes permiso para esta acción',
          'Si eres administrador, cierra sesión y vuelve a entrar.');
      }
      return throwError(() => error);
    })
  );
};
'@

Escribir 'src\app\interceptors\auth.interceptor.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { HttpClient, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { authInterceptor } from './auth.interceptor';
import { AuthService } from '../services/auth.service';
import { ToastService } from '../services/toast.service';

describe('authInterceptor', () => {
  let http: HttpClient;
  let httpMock: HttpTestingController;
  let auth: AuthService;
  const API = 'http://localhost:8080/api';

  function iniciarSesion(): void {
    auth.login({ username: 'admin', password: 'clave' }).subscribe();
    httpMock.expectOne(`${API}/auth/login`).flush({ token: 'mi-token', tipo: 'Bearer', expiraEnSegundos: 3600 });
  }

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        provideHttpClient(withInterceptors([authInterceptor])),
        provideHttpClientTesting()
      ]
    });
    http = TestBed.inject(HttpClient);
    httpMock = TestBed.inject(HttpTestingController);
    auth = TestBed.inject(AuthService);
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('agrega "Authorization: Bearer" cuando hay sesión', () => {
    iniciarSesion();
    http.post(`${API}/canchas`, {}).subscribe();
    const req = httpMock.expectOne(`${API}/canchas`);
    expect(req.request.headers.get('Authorization')).toBe('Bearer mi-token');
    req.flush({});
  });

  it('no agrega el header si no hay sesión', () => {
    http.get(`${API}/canchas`).subscribe();
    const req = httpMock.expectOne(`${API}/canchas`);
    expect(req.request.headers.has('Authorization')).toBe(false);
    req.flush({});
  });

  it('ante un 401 cierra la sesión y manda al login', () => {
    iniciarSesion();
    const router = TestBed.inject(Router);
    const navegar = vi.spyOn(router, 'navigate').mockResolvedValue(true);

    http.delete(`${API}/canchas/1`).subscribe({ error: () => undefined });
    httpMock.expectOne(`${API}/canchas/1`).flush(null, { status: 401, statusText: 'Unauthorized' });

    expect(auth.autenticado()).toBe(false);
    expect(navegar).toHaveBeenCalledWith(['/login'], expect.anything());
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Tu sesión expiró');
  });

  it('sin conexión con el backend muestra un toast de error', () => {
    http.get(`${API}/canchas`).subscribe({ error: () => undefined });
    httpMock.expectOne(`${API}/canchas`).error(new ProgressEvent('error'), { status: 0 });
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Sin conexión con el servidor');
  });

  it('ante un 403 avisa que la cuenta no tiene permiso (sin cerrar la sesión)', () => {
    iniciarSesion();
    http.get(`${API}/reportes/resumen`).subscribe({ error: () => undefined });
    httpMock.expectOne(`${API}/reportes/resumen`).flush(null, { status: 403, statusText: 'Forbidden' });

    expect(auth.autenticado()).toBe(true);
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('No tienes permiso para esta acción');
  });
});
'@

Escribir 'src\app\components\boton-google\boton-google.ts' @'
import { Component, ElementRef, afterNextRender, inject, output, signal, viewChild } from '@angular/core';
import { GoogleIdentityService } from '../../services/google-identity.service';

/**
 * Botón oficial "Continuar con Google". Emite el ID token cuando la persona elige su cuenta.
 * Si el script de Google no carga (sin Internet), muestra un aviso en lugar del botón.
 */
@Component({
  selector: 'app-boton-google',
  standalone: true,
  templateUrl: './boton-google.html',
  styleUrl: './boton-google.css'
})
export class BotonGoogle {
  private readonly google = inject(GoogleIdentityService);
  private readonly contenedor = viewChild.required<ElementRef<HTMLDivElement>>('contenedor');

  /** ID token de Google (se envía al backend para verificarlo). */
  readonly credencial = output<string>();
  readonly fallo = signal(false);

  constructor() {
    afterNextRender(() => {
      this.google
        .mostrarBoton(this.contenedor().nativeElement, (idToken) => this.credencial.emit(idToken))
        .catch(() => this.fallo.set(true));
    });
  }
}
'@

Escribir 'src\app\components\boton-google\boton-google.html' @'
<div class="boton-google" #contenedor></div>
@if (fallo()) {
  <p class="sin-google">No se pudo cargar el botón de Google. Revisa tu conexión a Internet y recarga la página.</p>
}
'@

Escribir 'src\app\components\boton-google\boton-google.css' @'
:host {
  display: flex;
  flex-direction: column;
  align-items: center;
}

.boton-google {
  min-height: 44px;
}

.sin-google {
  margin: 0;
  color: #b45309;
  font-size: 14px;
  text-align: center;
}
'@

Escribir 'src\app\components\login\login.ts' @'
import { Component, inject, signal } from '@angular/core';
import { ReactiveFormsModule, FormBuilder, Validators } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { AuthService } from '../../services/auth.service';
import { ToastService } from '../../services/toast.service';
import { mensajeDeError } from '../../models/api-error';
import { TokenResponse } from '../../models/auth';
import { BotonGoogle } from '../boton-google/boton-google';

/**
 * Dos formas de entrar:
 * - Clientes (y administradores con Gmail): botón "Continuar con Google".
 * - Administrador del recinto: usuario y clave del .env (se mantiene igual que antes).
 */
@Component({
  selector: 'app-login',
  standalone: true,
  imports: [ReactiveFormsModule, BotonGoogle],
  templateUrl: './login.html',
  styleUrl: './login.css'
})
export class Login {
  private readonly fb = inject(FormBuilder);
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly toast = inject(ToastService);

  readonly form = this.fb.nonNullable.group({
    username: ['', [Validators.required]],
    password: ['', [Validators.required]]
  });

  readonly enviando = signal(false);
  readonly errorMessage = signal('');
  readonly entrandoConGoogle = signal(false);
  readonly errorGoogle = signal('');

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    this.enviando.set(true);
    this.errorMessage.set('');

    this.auth.login(this.form.getRawValue()).subscribe({
      next: () => {
        this.toast.exito('Sesión iniciada', 'Bienvenido al panel de administración.');
        const returnUrl = this.route.snapshot.queryParamMap.get('returnUrl') || '/admin';
        this.router.navigateByUrl(returnUrl);
      },
      error: (err: HttpErrorResponse) => {
        this.enviando.set(false);
        if (err.status === 0) {
          this.errorMessage.set('No hay conexión con el servidor. Verifique que demospring esté corriendo.');
        } else {
          this.errorMessage.set(mensajeDeError(err, 'No fue posible iniciar sesión.'));
        }
      }
    });
  }

  /** Google ya confirmó la cuenta: el backend verifica el token y devuelve nuestro JWT. */
  conGoogle(idToken: string): void {
    this.entrandoConGoogle.set(true);
    this.errorGoogle.set('');

    this.auth.loginConGoogle(idToken).subscribe({
      next: (respuesta: TokenResponse) => {
        this.entrandoConGoogle.set(false);
        const esAdmin = respuesta.rol === 'ADMIN';
        this.toast.exito(`¡Hola, ${respuesta.nombre ?? 'bienvenido'}!`,
          esAdmin ? 'Entraste como administrador.' : 'Ya puedes reservar y ver tus reservas.');
        const porDefecto = esAdmin ? '/admin' : '/mis-reservas';
        this.router.navigateByUrl(this.route.snapshot.queryParamMap.get('returnUrl') || porDefecto);
      },
      error: (err: HttpErrorResponse) => {
        this.entrandoConGoogle.set(false);
        if (err.status === 0) {
          this.errorGoogle.set('No hay conexión con el servidor. Verifique que demospring esté corriendo.');
        } else {
          this.errorGoogle.set(mensajeDeError(err, 'No fue posible entrar con Google.'));
        }
      }
    });
  }

  /** true si el campo fue tocado y no cumple sus validaciones (para pintar el error). */
  invalido(campo: 'username' | 'password'): boolean {
    const control = this.form.controls[campo];
    return control.invalid && control.touched;
  }
}
'@

Escribir 'src\app\components\login\login.html' @'
<section class="login">
  <h1>Iniciar sesión</h1>

  <div class="google">
    <p class="intro">Entra con tu cuenta de Gmail para reservar canchas y ver tus reservas.</p>
    <app-boton-google (credencial)="conGoogle($event)" />
    @if (entrandoConGoogle()) {
      <p class="estado">Verificando tu cuenta de Google...</p>
    }
    @if (errorGoogle()) {
      <p class="error error-google">{{ errorGoogle() }}</p>
    }
  </div>

  <div class="separador"><span>Administrador del recinto</span></div>

  <form [formGroup]="form" (ngSubmit)="onSubmit()" novalidate>
    <label for="username">Usuario</label>
    <input id="username" type="text" formControlName="username" autocomplete="username"
           [class.input-error]="invalido('username')" />
    @if (invalido('username')) {
      <small class="field-error">El usuario es obligatorio.</small>
    }

    <label for="password">Contraseña</label>
    <input id="password" type="password" formControlName="password" autocomplete="current-password"
           [class.input-error]="invalido('password')" />
    @if (invalido('password')) {
      <small class="field-error">La contraseña es obligatoria.</small>
    }

    @if (errorMessage()) {
      <p class="error">{{ errorMessage() }}</p>
    }

    <button type="submit" [disabled]="enviando()">
      {{ enviando() ? 'Ingresando...' : 'Ingresar' }}
    </button>
  </form>
</section>
'@

Escribir 'src\app\components\login\login.css' @'
.login {
  max-width: 380px;
  margin: 60px auto;
  padding: 28px;
  background: #fff;
  border: 1px solid #dbe3ee;
  border-radius: 10px;
  box-shadow: 0 2px 8px #0f172a0d;
  color: #1f2937;
}

.login h1 {
  margin-top: 0;
}

.intro {
  color: #64748b;
  margin: 0 0 16px;
  text-align: center;
}

.google {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
}

.estado {
  margin: 0;
  color: #1d4ed8;
  font-weight: 600;
}

.error-google {
  text-align: center;
}

.separador {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 24px 0 4px;
  color: #64748b;
  font-size: 13px;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.03em;
}

.separador::before,
.separador::after {
  content: '';
  flex: 1;
  border-top: 1px solid #e2e8f0;
}

form {
  display: flex;
  flex-direction: column;
  gap: 6px;
}

label {
  font-weight: 600;
  margin-top: 8px;
}

input {
  padding: 10px 12px;
  border: 1px solid #cbd5e1;
  border-radius: 8px;
  font-size: 15px;
}

input:focus {
  outline: 2px solid #93c5fd;
  border-color: #2563eb;
}

.input-error {
  border-color: #dc2626;
}

.field-error {
  color: #b91c1c;
}

.error {
  color: #b91c1c;
  font-weight: 600;
  margin: 8px 0 0;
}

button {
  margin-top: 16px;
  padding: 12px;
  color: white;
  background: #2563eb;
  border: none;
  border-radius: 8px;
  font-weight: 600;
  font-size: 15px;
  cursor: pointer;
}

button:hover:not(:disabled) {
  background: #1d4ed8;
}

button:disabled {
  background: #93c5fd;
  cursor: default;
}
'@

Escribir 'src\app\components\login\login.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { Login } from './login';

describe('Login', () => {
  let fixture: ComponentFixture<Login>;
  let component: Login;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/auth/login';

  beforeEach(async () => {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Login],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(Login);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    await fixture.whenStable();
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('no envía nada si el formulario está vacío', () => {
    component.onSubmit();
    httpMock.expectNone(url);
    expect(component.invalido('username')).toBe(true);
  });

  it('con credenciales correctas navega a /admin', () => {
    const navegar = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    component.form.setValue({ username: 'admin', password: 'clave' });

    component.onSubmit();
    httpMock.expectOne(url).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600 });

    expect(navegar).toHaveBeenCalledWith('/admin');
  });

  it('con credenciales incorrectas muestra el mensaje del backend', async () => {
    component.form.setValue({ username: 'admin', password: 'mala' });

    component.onSubmit();
    httpMock.expectOne(url).flush(
      { status: 401, mensaje: 'Usuario o contrasena incorrectos' },
      { status: 401, statusText: 'Unauthorized' }
    );
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.error')?.textContent).toContain('Usuario o contrasena incorrectos');
  });

  it('con Google, un CLIENTE va a Mis reservas', () => {
    const navegar = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);

    component.conGoogle('id-token-de-google');
    const req = httpMock.expectOne('http://localhost:8080/api/auth/google');
    expect(req.request.body).toEqual({ idToken: 'id-token-de-google' });
    req.flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol: 'CLIENTE', nombre: 'Ana', email: 'ana@gmail.com', foto: null });

    expect(navegar).toHaveBeenCalledWith('/mis-reservas');
  });

  it('con Google, un token rechazado muestra el mensaje del backend', async () => {
    component.conGoogle('token-falso');
    httpMock.expectOne('http://localhost:8080/api/auth/google').flush(
      { status: 401, mensaje: 'La cuenta de Google no pudo verificarse. Intenta iniciar sesion de nuevo.' },
      { status: 401, statusText: 'Unauthorized' }
    );
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.error-google')?.textContent).toContain('no pudo verificarse');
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

/**
 * "Mis reservas" del cliente que entró con Google.
 * Próximas arriba (con botón Cancelar si aún no empiezan) e historial abajo.
 */
@Component({
  selector: 'app-mis-reservas',
  standalone: true,
  imports: [RouterLink],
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
      .filter((r) => r.estadoReserva === 'PENDIENTE')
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

  /** Texto amigable del estado para el cliente. */
  etiqueta(r: Reserva): string {
    switch (r.estadoReserva) {
      case 'PENDIENTE':
        return 'Pendiente de pago';
      case 'CONFIRMADA':
        return 'Confirmada';
      default:
        return 'Cancelada';
    }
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
          Tienes <strong>S/ {{ totalPorPagar() }}</strong> pendientes de pago. Paga en el recinto antes de jugar.
        </p>
      }
      <div class="tarjetas">
        @for (r of proximas(); track r.id) {
          <article class="tarjeta">
            <div class="tarjeta-top">
              <strong>{{ r.canchaNombre }}</strong>
              <span class="chip" [class]="r.estadoReserva.toLowerCase()">{{ etiqueta(r) }}</span>
            </div>
            <p class="cuando">{{ r.fechaReserva }} · {{ hhmm(r.horaInicio) }}–{{ hhmm(r.horaFin) }}</p>
            <p class="monto">S/ {{ r.totalPago }} <small>· Reserva #{{ r.id }}</small></p>
            <button type="button" class="danger" [disabled]="cancelando() === r.id" (click)="cancelar(r)">
              {{ cancelando() === r.id ? 'Cancelando...' : 'Cancelar' }}
            </button>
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

.danger {
  align-self: flex-start;
  margin-top: 6px;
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
  imports: [ReactiveFormsModule, RouterLink],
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

  seleccionar(slot: Slot): void {
    if (slot.estado !== 'libre') return;
    this.reservaCreada.set(null);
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
        const detalle = `${reserva.canchaNombre}, ${reserva.fechaReserva} ${hhmm(reserva.horaInicio)}–${hhmm(reserva.horaFin)} · S/ ${reserva.totalPago}`;
        if (esCliente) {
          this.toast.exito(`Reserva #${reserva.id} registrada`, `${detalle}. Pendiente de pago: la verás en "Mis reservas".`);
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
      @if (auth.esCliente()) {
        · <a routerLink="/mis-reservas">Ver mis reservas</a>
      }
    </p>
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
            <p class="nota-pago">La reserva queda <strong>pendiente de pago</strong>: pagas en el recinto antes de jugar.</p>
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
'@

Escribir 'src\app\components\reservar\reservar.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Reservar } from './reservar';
import { AuthService } from '../../services/auth.service';
import { ToastService } from '../../services/toast.service';
import { Disponibilidad } from '../../models/reserva';

describe('Reservar', () => {
  let fixture: ComponentFixture<Reservar>;
  let component: Reservar;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  // 08:00–12:00, con 09:00–10:00 ocupado
  const disponibilidad: Disponibilidad = {
    idCancha: 1, canchaNombre: 'Cancha Norte', estadoCancha: 'DISPONIBLE', precioHora: 80,
    fecha: '2099-01-01', horaApertura: '08:00:00', horaCierre: '12:00:00',
    ocupados: [{ horaInicio: '09:00:00', horaFin: '10:00:00' }],
    libres: [
      { horaInicio: '08:00:00', horaFin: '09:00:00' },
      { horaInicio: '10:00:00', horaFin: '11:00:00' },
      { horaInicio: '11:00:00', horaFin: '12:00:00' }
    ]
  };

  async function iniciar(conSesion: boolean, comoCliente = false) {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Reservar],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);

    if (conSesion && comoCliente) {
      TestBed.inject(AuthService).loginConGoogle('id-token').subscribe();
      httpMock.expectOne(`${API}/auth/google`).flush({
        token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol: 'CLIENTE', nombre: 'Ana Pérez', email: 'ana@gmail.com', foto: null
      });
    } else if (conSesion) {
      TestBed.inject(AuthService).login({ username: 'admin', password: 'x' }).subscribe();
      httpMock.expectOne(`${API}/auth/login`).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600 });
    }

    fixture = TestBed.createComponent(Reservar);
    component = fixture.componentInstance;
    fixture.detectChanges();

    httpMock.expectOne((r) => r.url === `${API}/canchas`).flush({
      contenido: [{ id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    component.busqueda.controls.fecha.setValue('2099-01-01');
    // setValue de cancha y de fecha disparan consultas: respondemos todas
    httpMock.match((r) => r.url === `${API}/reservas/disponibilidad`).forEach((r) => r.flush(disponibilidad));
    await fixture.whenStable();
  }

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('arma la grilla con libres y ocupados', async () => {
    await iniciar(false);
    expect(component.slots().map((s) => `${s.inicio}:${s.estado}`))
      .toEqual(['08:00:libre', '09:00:ocupado', '10:00:libre', '11:00:libre']);
  });

  it('no permite un rango que pisa un horario ocupado', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[0]); // 08:00
    component.cliente.controls.duracion.setValue(2); // 08–10 choca con 09–10
    expect(component.finSeleccionado()).toBeNull();

    component.seleccionar(component.slots()[2]); // 10:00
    expect(component.finSeleccionado()).toBe('12:00');
    expect(component.total()).toBe(160);
  });

  it('sin sesión pide iniciar sesión para reservar', async () => {
    await iniciar(false);
    component.seleccionar(component.slots()[0]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('inicia sesión con tu cuenta de Google');
  });

  it('con sesión hace POST con los datos correctos', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[2]);
    component.cliente.setValue({ clienteNombre: 'Juan Pérez', clienteTelefono: '987654321', duracion: 1 });

    component.reservar();
    const req = httpMock.expectOne(`${API}/reservas`);
    expect(req.request.body).toEqual({
      idCancha: 1, clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00', horaFin: '11:00', estadoReserva: 'CONFIRMADA'
    });
    req.flush({ id: 7, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00:00', horaFin: '11:00:00', totalPago: 80, estadoReserva: 'CONFIRMADA' },
      { status: 201, statusText: 'Created' });
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);

    expect(component.reservaCreada()?.id).toBe(7);
    expect(TestBed.inject(ToastService).toasts()[0]).toEqual(
      expect.objectContaining({ tipo: 'exito', titulo: 'Reserva #7 confirmada' }));
  });

  it('un cliente con Google reserva en /api/mis-reservas sin escribir su nombre', async () => {
    await iniciar(true, true);
    expect(component.cliente.controls.clienteNombre.value).toBe('Ana Pérez');
    component.seleccionar(component.slots()[2]);
    component.cliente.controls.clienteTelefono.setValue('987654321');

    component.reservar();
    const req = httpMock.expectOne(`${API}/mis-reservas`);
    expect(req.request.body).toEqual({
      idCancha: 1, clienteTelefono: '987654321', fechaReserva: '2099-01-01', horaInicio: '10:00', horaFin: '11:00'
    });
    req.flush({ id: 9, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00:00', horaFin: '11:00:00', totalPago: 80, estadoReserva: 'PENDIENTE' },
      { status: 201, statusText: 'Created' });
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);

    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Reserva #9 registrada');
    expect(component.cliente.controls.clienteNombre.value).toBe('Ana Pérez');
  });

  it('si el backend responde 409 (doble reserva) muestra el mensaje y recarga la grilla', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[0]);
    component.cliente.setValue({ clienteNombre: 'Ana', clienteTelefono: '', duracion: 1 });

    component.reservar();
    httpMock.expectOne(`${API}/reservas`).flush(
      { status: 409, mensaje: 'El horario seleccionado ya se encuentra reservado para esta cancha' },
      { status: 409, statusText: 'Conflict' }
    );
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);
    await fixture.whenStable();

    const toast = TestBed.inject(ToastService).toasts().find((t) => t.tipo === 'error');
    expect(toast?.titulo).toBe('Horario no disponible');
    expect(toast?.detalle).toContain('ya se encuentra reservado');
  });

  it('preselecciona fecha y hora que llegan desde las tarjetas de inicio', async () => {
    TestBed.resetTestingModule();
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Reservar],
      providers: [
        provideRouter([]), provideHttpClient(), provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({ cancha: '1', fecha: '2099-01-01', hora: '10:00' }) } } }
      ]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Reservar);
    component = fixture.componentInstance;
    fixture.detectChanges();

    expect(component.busqueda.controls.fecha.value).toBe('2099-01-01');
    httpMock.expectOne((r) => r.url === `${API}/canchas`).flush({
      contenido: [{ id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    const req = httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`);
    expect(req.request.params.get('fecha')).toBe('2099-01-01');
    req.flush(disponibilidad);

    expect(component.inicioSeleccionado()).toBe('10:00');
  });
});
'@

Escribir 'src\app\app.ts' @'
import { Component, inject } from '@angular/core';
import { Router, RouterLink, RouterOutlet } from '@angular/router';
import { AuthService } from './services/auth.service';
import { ToastService } from './services/toast.service';
import { GoogleIdentityService } from './services/google-identity.service';
import { ToastContainer } from './components/toast-container/toast-container';

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, RouterLink, ToastContainer],
  templateUrl: './app.html',
  styleUrl: './app.css'
})
export class App {
  protected readonly auth = inject(AuthService);
  private readonly router = inject(Router);
  private readonly toast = inject(ToastService);
  private readonly google = inject(GoogleIdentityService);

  cerrarSesion(): void {
    this.auth.logout();
    this.google.olvidarCuenta();
    this.toast.info('Sesión cerrada');
    this.router.navigateByUrl('/');
  }

  /** Iniciales para el avatar cuando la cuenta no tiene foto ("Ana Pérez" → "AP"). */
  iniciales(nombre: string | undefined): string {
    return (nombre ?? '?')
      .split(' ')
      .filter((parte) => parte.length > 0)
      .slice(0, 2)
      .map((parte) => parte[0].toUpperCase())
      .join('');
  }
}
'@

Escribir 'src\app\app.html' @'
<header class="topbar">
  <a routerLink="/">Gestión de Canchas</a>
  <nav>
    <a routerLink="/">Inicio</a>
    <a routerLink="/canchas">Canchas</a>
    <a routerLink="/reservar">Reservar</a>
    <a routerLink="/campeonatos">Campeonatos</a>
    @if (auth.autenticado()) {
      @if (auth.esAdmin()) {
        <a routerLink="/admin">Administración</a>
      }
      @if (auth.usuario()?.email) {
        <a routerLink="/mis-reservas">Mis reservas</a>
      }
      <span class="usuario" [title]="auth.usuario()?.email ?? 'Administrador'">
        @if (auth.usuario()?.foto; as foto) {
          <img class="avatar" [src]="foto" alt="" referrerpolicy="no-referrer" />
        } @else {
          <span class="avatar iniciales">{{ iniciales(auth.usuario()?.nombre) }}</span>
        }
        <span class="nombre">{{ auth.usuario()?.nombre }}</span>
        @if (auth.esAdmin()) {
          <span class="rol">ADMIN</span>
        }
      </span>
      <button type="button" class="logout" (click)="cerrarSesion()">Cerrar sesión</button>
    } @else {
      <a routerLink="/login">Iniciar sesión</a>
    }
  </nav>
</header>
<router-outlet />
<app-toast-container />
'@

Escribir 'src\app\app.css' @'
.topbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 16px;
  padding: 20px 5%;
  background: #1e3a8a;
}

.topbar a {
  color: white;
  text-decoration: none;
  font-weight: 600;
}

.topbar nav {
  display: flex;
  gap: 18px;
}

.topbar nav {
  align-items: center;
}

.logout {
  padding: 6px 12px;
  color: white;
  background: transparent;
  border: 1px solid #93c5fd;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
}

.logout:hover {
  background: #1d4ed8;
}

.topbar nav {
  flex-wrap: wrap;
  justify-content: flex-end;
}

.usuario {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 4px 10px 4px 4px;
  color: white;
  background: #1d4ed8;
  border-radius: 999px;
}

.avatar {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  object-fit: cover;
}

.iniciales {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: #1e3a8a;
  background: #dbeafe;
  font-size: 12px;
  font-weight: 700;
}

.nombre {
  max-width: 160px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-weight: 600;
}

.rol {
  padding: 1px 6px;
  color: #1e3a8a;
  background: #fde68a;
  border-radius: 4px;
  font-size: 11px;
  font-weight: 700;
}
'@

Escribir 'src\app\app.routes.ts' @'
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
import { MisReservas } from './components/mis-reservas/mis-reservas';
import { authGuard } from './guards/auth.guard';
import { adminGuard } from './guards/admin.guard';

export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio | Gestión de Canchas' },
  { path: 'canchas', component: CanchasList, title: 'Listado de canchas' },
  { path: 'reservar', component: Reservar, title: 'Reservar cancha' },
  { path: 'campeonatos', component: CampeonatosList, title: 'Campeonatos' },
  { path: 'campeonatos/:id', component: CampeonatoDetalle, title: 'Campeonato' },
  { path: 'login', component: Login, title: 'Iniciar sesión' },
  { path: 'mis-reservas', component: MisReservas, canActivate: [authGuard], title: 'Mis reservas' },
  {
    path: 'admin',
    canActivate: [adminGuard],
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

# El JSON que descarga Google (client_secret_*.json) contiene el secreto: nunca a Git
$gi = Join-Path (Split-Path $base) '.gitignore'
if (-not (Test-Path $gi) -or -not (Select-String -Path $gi -Pattern 'client_secret' -Quiet)) {
  Add-Content -Path $gi -Value "`r`n# Credenciales de Google`r`nclient_secret*.json" -Encoding UTF8
  Write-Host "  OK  C:\Angular\.gitignore (client_secret*.json)" -ForegroundColor Green
}

Write-Host "`nListo: 31 archivos escritos." -ForegroundColor Cyan
