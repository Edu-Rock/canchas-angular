/**
 * Cuerpo de error que devuelve el GlobalExceptionHandler del backend (ApiError.java).
 * "errores" solo viene en los 400 de validación: { campo: mensaje }.
 */
export interface ApiError {
  timestamp: string;
  status: number;
  error: string;
  mensaje: string;
  ruta: string;
  errores?: Record<string, string>;
}

/** Saca el mensaje del backend de un error HTTP, o devuelve el texto por defecto. */
export function mensajeDeError(error: unknown, porDefecto: string): string {
  const cuerpo = (error as { error?: Partial<ApiError> } | null)?.error;
  return typeof cuerpo?.mensaje === 'string' && cuerpo.mensaje ? cuerpo.mensaje : porDefecto;
}
