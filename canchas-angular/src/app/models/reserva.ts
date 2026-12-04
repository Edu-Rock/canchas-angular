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
  /** Código para el check-in en el recinto, ej. "CG-7KX9M2" (mejora 1). */
  codigo?: string | null;
  /** Momento del check-in "yyyy-MM-ddTHH:mm:ss", o null si el cliente todavía no llega. */
  fechaAsistencia?: string | null;
  /** null = reserva normal; "TORNEO" = horario de un partido de campeonato (mejora 4). */
  origen?: 'TORNEO' | null;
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
  /** Precio de ese bloque (solo en los libres; mejora 2). */
  precio?: number | null;
  /** En los ocupados: "RESERVA" o "TORNEO" (mejora 4). */
  motivo?: 'RESERVA' | 'TORNEO' | null;
  /** En los de torneo: "Copa Verano: Halcones vs Real Barrio". */
  detalle?: string | null;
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
  /** Precio en hora punta; null = siempre el precio normal (mejora 2). */
  precioHoraPunta?: number | null;
  /** Desde qué hora rige la hora punta, "18:00:00". */
  horaPuntaDesde?: string | null;
  /** true = sábado o domingo: todo el día es hora punta. */
  puntaTodoElDia?: boolean;
}

/** Precio de la hora que empieza en "inicio" ("18:00") según la franja (mejora 2). */
export function precioDeLaHora(d: Disponibilidad, inicio: string): number {
  return esHoraPunta(d, inicio) ? (d.precioHoraPunta as number) : d.precioHora;
}

/** true si la cancha tiene precio de hora punta y esa hora cae en la franja. */
export function esHoraPunta(d: Disponibilidad, inicio: string): boolean {
  if (!d.precioHoraPunta) return false;
  return !!d.puntaTodoElDia || (!!d.horaPuntaDesde && inicio >= hhmm(d.horaPuntaDesde));
}

/** Bloque de torneo que cubre la hora que empieza en "inicio" ("09:00"), o undefined (mejora 4). */
export function bloqueDeTorneo(d: Disponibilidad, inicio: string): Bloque | undefined {
  return d.ocupados.find((b) => b.motivo === 'TORNEO' && hhmm(b.horaInicio) <= inicio && inicio < hhmm(b.horaFin));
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