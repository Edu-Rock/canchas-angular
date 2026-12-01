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