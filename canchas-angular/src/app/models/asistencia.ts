import { Reserva } from './reserva';

/**
 * Reporte de inasistencias (InasistenciasResponse.java → GET /api/reportes/inasistencias).
 * Reservas CONFIRMADAS cuyo horario ya terminó: con check-in = asistidas, sin check-in = inasistencias.
 */
export interface Inasistencias {
  desde: string;
  hasta: string;
  reservasTerminadas: number;
  asistidas: number;
  inasistencias: number;
  /** 0 a 100, con un decimal. */
  porcentajeInasistencia: number;
  /** Reservas sin check-in, de la más antigua a la más reciente. */
  detalle: Reserva[];
}

/** Dirección que lleva el QR del recibo: al escanearla con el celular del recinto abre el check-in con el código. */
export function urlCheckIn(origen: string, codigo: string): string {
  return `${origen}/admin/check-in?codigo=${encodeURIComponent(codigo)}`;
}
