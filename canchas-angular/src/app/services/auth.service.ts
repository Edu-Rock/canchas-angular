import { Injectable, computed, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, tap } from 'rxjs';
import { API_URL } from '../api.config';
import { LoginRequest, TokenResponse } from '../models/auth';

const CLAVE_TOKEN = 'canchas_token';
const CLAVE_EXPIRA = 'canchas_token_expira';

@Injectable({
  providedIn: 'root'
})
export class AuthService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/auth`;

  /** Token actual (null si no hay sesión). Se recupera de localStorage al recargar la página. */
  private readonly token = signal<string | null>(this.leerTokenGuardado());

  /** true si hay una sesión válida. Úsalo en las plantillas: auth.autenticado() */
  readonly autenticado = computed(() => this.token() !== null);

  /** POST /api/auth/login. Si sale bien, guarda el token y su fecha de expiración. */
  login(credenciales: LoginRequest): Observable<TokenResponse> {
    return this.http.post<TokenResponse>(`${this.apiUrl}/login`, credenciales).pipe(
      tap((respuesta) => this.guardarSesion(respuesta))
    );
  }

  logout(): void {
    localStorage.removeItem(CLAVE_TOKEN);
    localStorage.removeItem(CLAVE_EXPIRA);
    this.token.set(null);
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
    localStorage.setItem(CLAVE_TOKEN, respuesta.token);
    localStorage.setItem(CLAVE_EXPIRA, String(expiraEn));
    this.token.set(respuesta.token);
  }

  private leerTokenGuardado(): string | null {
    const guardado = localStorage.getItem(CLAVE_TOKEN);
    if (!guardado || this.expirado()) {
      localStorage.removeItem(CLAVE_TOKEN);
      localStorage.removeItem(CLAVE_EXPIRA);
      return null;
    }
    return guardado;
  }

  private expirado(): boolean {
    const expiraEn = Number(localStorage.getItem(CLAVE_EXPIRA));
    return !expiraEn || Date.now() >= expiraEn;
  }
}
