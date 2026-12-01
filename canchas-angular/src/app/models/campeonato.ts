/** Estados válidos (EstadoCampeonato.java). */
export type EstadoCampeonato = 'INSCRIPCIONES' | 'EN_CURSO' | 'FINALIZADO' | 'CANCELADO';

export const ESTADOS_CAMPEONATO: readonly EstadoCampeonato[] = ['INSCRIPCIONES', 'EN_CURSO', 'FINALIZADO', 'CANCELADO'];

/** Inscripción en línea (ModoInscripcion.java): la elige el administrador en cada campeonato. */
export type ModoInscripcion = 'APROBACION' | 'DIRECTA';

export const MODOS_INSCRIPCION: { valor: ModoInscripcion; nombre: string; ayuda: string }[] = [
  { valor: 'APROBACION', nombre: 'Con aprobación del administrador',
    ayuda: 'El cliente envía la solicitud y tú la apruebas o rechazas en "Gestionar torneo".' },
  { valor: 'DIRECTA', nombre: 'Directa',
    ayuda: 'El equipo queda inscrito al instante si hay cupo y el nombre no se repite.' }
];

/** Fases del torneo, en orden (Fase.java). */
export type Fase = 'GRUPOS' | 'CUARTOS' | 'SEMIFINAL' | 'FINAL';

export const FASES_ELIMINATORIAS: readonly Fase[] = ['CUARTOS', 'SEMIFINAL', 'FINAL'];

export const NOMBRE_FASE: Record<Fase, string> = {
  GRUPOS: 'Fase de grupos',
  CUARTOS: 'Cuartos de final',
  SEMIFINAL: 'Semifinal',
  FINAL: 'Final'
};

/** Cantidades de equipos con las que se puede generar el fixture. */
export const CANTIDADES_VALIDAS: readonly number[] = [8, 10, 12, 14, 16];
export const MAX_EQUIPOS = 16;

/** CampeonatoResponse.java */
export interface Campeonato {
  id: number;
  nombre: string;
  fechaInicio: string;
  fechaFin: string | null;
  premio: number | null;
  estado: EstadoCampeonato;
  campeon: string | null;
  /** Agregado con la inscripción en línea. */
  modoInscripcion?: ModoInscripcion;
}

/** CampeonatoRequest.java */
export interface CampeonatoRequest {
  nombre: string;
  fechaInicio: string;
  fechaFin: string | null;
  premio: number | null;
  estado?: EstadoCampeonato;
  modoInscripcion?: ModoInscripcion;
}

/** JugadorResponse.java */
export interface Jugador {
  id: number;
  nombre: string;
  numeroCamiseta: number | null;
}

/** JugadorRequest.java */
export interface JugadorRequest {
  nombre: string;
  numeroCamiseta: number | null;
}

/** EquipoResponse.java (telefono llega null si no hay sesión). */
export interface Equipo {
  id: number;
  idCampeonato: number;
  nombre: string;
  delegado: string | null;
  telefono: string | null;
  grupo: string | null;
  jugadores: Jugador[];
}

/** EquipoRequest.java */
export interface EquipoRequest {
  nombre: string;
  delegado: string | null;
  telefono: string | null;
  jugadores: JugadorRequest[];
}

/** GolResponse.java */
export interface Gol {
  idJugador: number;
  jugador: string;
  idEquipo: number;
  cantidad: number;
}

/** PartidoResponse.java */
export interface Partido {
  id: number;
  idCampeonato: number;
  fase: Fase;
  grupo: string | null;
  jornada: number | null;
  llave: number | null;
  idLocal: number;
  local: string;
  idVisitante: number;
  visitante: string;
  golesLocal: number | null;
  golesVisitante: number | null;
  penalesLocal: number | null;
  penalesVisitante: number | null;
  estado: 'PENDIENTE' | 'JUGADO';
  idGanador: number | null;
  ganador: string | null;
  goles: Gol[];
}

/** GolRequest.java */
export interface GolRequest {
  idJugador: number;
  cantidad: number;
}

/** ResultadoRequest.java */
export interface ResultadoRequest {
  golesLocal: number;
  golesVisitante: number;
  penalesLocal: number | null;
  penalesVisitante: number | null;
  goles: GolRequest[];
}

/** Fila de PosicionesResponse.java */
export interface FilaPosicion {
  posicion: number;
  idEquipo: number;
  equipo: string;
  pj: number;
  pg: number;
  pe: number;
  pp: number;
  gf: number;
  gc: number;
  dg: number;
  pts: number;
  clasificado: boolean;
}

/** PosicionesResponse.java */
export interface PosicionesGrupo {
  grupo: string;
  filas: FilaPosicion[];
}

/** GoleadorResponse.java */
export interface Goleador {
  posicion: number;
  idJugador: number;
  jugador: string;
  equipo: string;
  goles: number;
}