/** Cuerpo de POST /api/auth/login. Tiene la misma forma que LoginRequest.java. */
export interface LoginRequest {
  username: string;
  password: string;
}

/** Respuesta de POST /api/auth/login. Tiene la misma forma que TokenResponse.java. */
export interface TokenResponse {
  token: string;
  tipo: string;
  expiraEnSegundos: number;
}
