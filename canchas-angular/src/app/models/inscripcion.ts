import { JugadorRequest } from './campeonato';

export type EstadoSolicitud = 'PENDIENTE' | 'APROBADA' | 'RECHAZADA' | 'RETIRADA';

/** Cuerpo de POST /api/mis-inscripciones (InscripcionRequest.java). El delegado es la persona de la cuenta. */
export interface InscripcionRequest {
  idCampeonato: number;
  nombreEquipo: string;
  telefono: string;
  jugadores: JugadorRequest[];
}

/** SolicitudInscripcionResponse.java */
export interface SolicitudInscripcion {
  id: number;
  idCampeonato: number;
  campeonatoNombre: string;
  nombreEquipo: string;
  delegado: string | null;
  telefono: string | null;
  correo: string;
  jugadores: JugadorRequest[];
  estado: EstadoSolicitud;
  motivoRechazo: string | null;
  idEquipo: number | null;
  fechaSolicitud: string;
  fechaRespuesta: string | null;
}

export const NOMBRE_ESTADO_SOLICITUD: Record<EstadoSolicitud, string> = {
  PENDIENTE: 'Pendiente de aprobación',
  APROBADA: 'Inscrito',
  RECHAZADA: 'Rechazada',
  RETIRADA: 'Retirada'
};