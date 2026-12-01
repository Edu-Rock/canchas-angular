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