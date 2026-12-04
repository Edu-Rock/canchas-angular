/**
 * Valores válidos de estado. Deben coincidir con el enum EstadoCancha.java del backend.
 */
export type EstadoCancha = 'DISPONIBLE' | 'MANTENIMIENTO' | 'INACTIVA';

/** Lista para llenar <select> en los formularios. */
export const ESTADOS_CANCHA: readonly EstadoCancha[] = ['DISPONIBLE', 'MANTENIMIENTO', 'INACTIVA'];

/** Modalidades de juego (Modalidad.java). */
export type Modalidad = 'FUTBOL_5' | 'FUTBOL_6' | 'FUTBOL_7' | 'FUTBOL_8' | 'FUTBOL_9' | 'FUTBOL_11';

/** Para el <select> del formulario: etiqueta y jugadores por defecto (los dos equipos). */
export const MODALIDADES: readonly { valor: Modalidad; etiqueta: string; jugadores: number }[] = [
  { valor: 'FUTBOL_5', etiqueta: 'Fútbol 5', jugadores: 10 },
  { valor: 'FUTBOL_6', etiqueta: 'Fútbol 6', jugadores: 12 },
  { valor: 'FUTBOL_7', etiqueta: 'Fútbol 7', jugadores: 14 },
  { valor: 'FUTBOL_8', etiqueta: 'Fútbol 8', jugadores: 16 },
  { valor: 'FUTBOL_9', etiqueta: 'Fútbol 9', jugadores: 18 },
  { valor: 'FUTBOL_11', etiqueta: 'Fútbol 11', jugadores: 22 }
];

/** "FUTBOL_7" → "Fútbol 7" */
export function nombreModalidad(m: string | null | undefined): string {
  return MODALIDADES.find((x) => x.valor === m)?.etiqueta ?? '';
}

/** Lo que devuelve el backend (GET). Tiene la misma forma que CanchaResponse.java. */
export interface Cancha {
  id: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
  /** Detalles opcionales (fase 3). */
  imagenUrl?: string | null;
  modalidad?: Modalidad | null;
  capacidadJugadores?: number | null;
  /** Precio en hora punta (desde las 18:00 y fines de semana). null = siempre el precio normal (mejora 2). */
  precioHoraPunta?: number | null;
}

/** "S/ 80/h · S/ 100 hora punta" o "S/ 80/h". */
export function textoPrecio(c: { precioHora: number; precioHoraPunta?: number | null }): string {
  return c.precioHoraPunta ? `S/ ${c.precioHora}/h · S/ ${c.precioHoraPunta} hora punta` : `S/ ${c.precioHora}/h`;
}

/** Lo que se envía al backend en POST y PUT (sin id: lo genera la base de datos). */
export type CanchaRequest = Omit<Cancha, 'id'>;

/** Respuesta de PATCH /api/canchas/{id}/estado (CambioEstadoCanchaResponse.java). */
export interface CambioEstadoCancha {
  cancha: Cancha;
  /** Reservas activas desde hoy en una cancha que ya no está DISPONIBLE (0 si vuelve a DISPONIBLE). */
  reservasFuturasAfectadas: number;
}

/** GET /api/canchas/disponibilidad?fecha= (DisponibilidadDiaResponse.java). Público. */
export interface DisponibilidadDia {
  idCancha: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
  imagenUrl: string | null;
  modalidad: Modalidad | null;
  capacidadJugadores: number | null;
  fecha: string;
  horasTotales: number;
  horasReservadas: number;
  /** Bloques de 1 hora que aún se pueden reservar (si es hoy, sin contar los que ya pasaron). */
  horasLibres: number;
  /** "HH:mm" o "HH:mm:ss"; null si no queda ninguno. */
  proximoLibre: string | null;
  /** Precio en hora punta (mejora 2); null = siempre el precio normal. */
  precioHoraPunta?: number | null;
}