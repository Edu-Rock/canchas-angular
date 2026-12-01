import { Reserva } from './reserva';

/** Cuerpo de POST /api/mis-reservas/{id}/pagar-yape (PagoYapeRequest.java). Solo el token: el monto lo pone el backend. */
export interface PagoYapeRequest {
  token: string;
}

/** Respuesta del pago (PagoResponse.java). */
export interface PagoResponse {
  /** true = pago acreditado: la reserva quedó CONFIRMADA. */
  aprobado: boolean;
  /** status de Mercado Pago: approved, rejected, in_process. */
  estado: string;
  /** status_detail de Mercado Pago (ej. accredited, cc_rejected_call_for_authorize). */
  detalle: string | null;
  /** Explicación en español para mostrar al cliente. */
  mensaje: string;
  idPagoMercadoPago: string | null;
  reserva: Reserva;
}