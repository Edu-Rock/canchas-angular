import { MetodoPago, EstadoReserva } from './reserva';

/**
 * Comprobante de pago (recibo interno) de una reserva pagada (ComprobanteResponse.java).
 * GET /api/mis-reservas/{id}/comprobante (cliente) o GET /api/reservas/{id}/comprobante (admin).
 * No reemplaza a una boleta de venta electrónica de SUNAT.
 */
export interface Comprobante {
  /** Serie y correlativo, ej. "R001-00000012". */
  numero: string;
  /** Fecha y hora del pago aprobado, "yyyy-MM-ddTHH:mm:ss". */
  fechaEmision: string;
  idReserva: number;
  clienteNombre: string;
  clienteEmail: string | null;
  clienteTelefono: string | null;
  canchaNombre: string;
  fechaReserva: string;
  horaInicio: string;
  horaFin: string;
  horas: number;
  precioHora: number;
  total: number;
  metodoPago: MetodoPago;
  /** Número de operación de Mercado Pago (null en efectivo). */
  idOperacion: string | null;
  estadoReserva: EstadoReserva;
  /** Código para el check-in (ej. "CG-7KX9M2"); va en el QR del recibo. */
  codigoReserva?: string | null;
}