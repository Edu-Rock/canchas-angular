/**
 * Valores válidos de estado. Deben coincidir con el enum EstadoCancha.java del backend.
 */
export type EstadoCancha = 'DISPONIBLE' | 'MANTENIMIENTO' | 'INACTIVA';

/** Lista para llenar <select> en los formularios. */
export const ESTADOS_CANCHA: readonly EstadoCancha[] = ['DISPONIBLE', 'MANTENIMIENTO', 'INACTIVA'];

/** Lo que devuelve el backend (GET). Tiene la misma forma que Cancha.java. */
export interface Cancha {
  id: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
}

/** Lo que se envía al backend en POST y PUT (sin id: lo genera la base de datos). */
export type CanchaRequest = Omit<Cancha, 'id'>;
