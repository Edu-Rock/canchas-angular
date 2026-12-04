import { Campeonato, EstadoCampeonato, Equipo, Fase, Goleador, MAX_EQUIPOS, Partido, PosicionesGrupo } from './campeonato';

/** Lo que se pide al backend de un campeonato para armar su tarjeta (posiciones y goleadores solo si ya se juega). */
export interface DatosTorneo {
  campeonato: Campeonato;
  equipos: Equipo[];
  partidos: Partido[];
  posiciones: PosicionesGrupo[];
  goleadores: Goleador[];
}

/** Una fase de la línea de avance: hecha, la actual o por jugar. */
export interface PasoFase {
  fase: Fase;
  nombre: string;
  estado: 'hecha' | 'actual' | 'pendiente';
}

/** Todo lo que muestra una tarjeta de campeonato (ya calculado, la plantilla solo lo pinta). */
export interface TarjetaTorneo {
  id: number;
  nombre: string;
  estado: EstadoCampeonato;
  premio: number | null;
  fechas: string;
  formato: string;
  equipos: number;
  cupoMaximo: number;
  /** Iniciales de los equipos inscritos ("Los Halcones" → "LH"), como escudos. */
  escudos: string[];
  /** Cuenta regresiva hasta el inicio; null si ya empezó. */
  faltan: { dias: number; horas: number } | null;
  fases: PasoFase[];
  partidosJugados: number;
  partidosTotales: number;
  goles: number;
  proximo: { partido: string; donde: string | null } | null;
  lider: { equipo: string; pts: number } | null;
  goleador: { jugador: string; goles: number } | null;
  campeon: string | null;
  subcampeon: string | null;
}

const NOMBRE_CORTO: Record<Fase, string> = { GRUPOS: 'Grupos', CUARTOS: 'Cuartos', SEMIFINAL: 'Semis', FINAL: 'Final' };
const MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
const DIAS = ['dom', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb'];

/** Orden de la página: primero lo que admite equipos, luego lo que se juega y al final lo terminado. */
export const ORDEN_ESTADO: Record<EstadoCampeonato, number> = { INSCRIPCIONES: 0, EN_CURSO: 1, FINALIZADO: 2, CANCELADO: 3 };

/** "2026-12-08" + "2026-12-09" → "8 – 9 dic 2026"; meses o años distintos se escriben completos. */
export function textoFechas(inicio: string, fin: string | null): string {
  const [a1, m1, d1] = inicio.split('-').map(Number);
  if (!fin || fin === inicio) return `${d1} ${MESES[m1 - 1]} ${a1}`;
  const [a2, m2, d2] = fin.split('-').map(Number);
  if (a1 === a2 && m1 === m2) return `${d1} – ${d2} ${MESES[m1 - 1]} ${a1}`;
  if (a1 === a2) return `${d1} ${MESES[m1 - 1]} – ${d2} ${MESES[m2 - 1]} ${a1}`;
  return `${d1} ${MESES[m1 - 1]} ${a1} – ${d2} ${MESES[m2 - 1]} ${a2}`;
}

/** "Los Galácticos de la Pista" → "LG"; "Halcones" → "HA". */
export function iniciales(nombre: string): string {
  const palabras = nombre.trim().split(/\s+/).filter((p) => p.length > 0);
  if (palabras.length === 0) return '?';
  if (palabras.length === 1) return palabras[0].slice(0, 2).toUpperCase();
  return (palabras[0][0] + palabras[1][0]).toUpperCase();
}

/** Días y horas que faltan hasta las 00:00 del día de inicio; null si ya empezó. */
export function cuentaRegresiva(inicio: string, ahora: Date): { dias: number; horas: number } | null {
  const [a, m, d] = inicio.split('-').map(Number);
  const ms = new Date(a, m - 1, d).getTime() - ahora.getTime();
  if (ms <= 0) return null;
  const horasTotales = Math.floor(ms / 3_600_000);
  return { dias: Math.floor(horasTotales / 24), horas: horasTotales % 24 };
}

/** Fases que tendrá el torneo: con 12 equipos o más hay cuartos de final (ReglasTorneo.java). */
function fasesDelTorneo(equipos: number): Fase[] {
  return equipos >= 12 ? ['GRUPOS', 'CUARTOS', 'SEMIFINAL', 'FINAL'] : ['GRUPOS', 'SEMIFINAL', 'FINAL'];
}

/** La fase actual es la del primer partido pendiente, en el orden de las fases. */
function lineaDeFases(equipos: number, partidos: Partido[], estado: EstadoCampeonato): PasoFase[] {
  const fases = fasesDelTorneo(equipos);
  const pendiente = fases.find((f) => partidos.some((p) => p.fase === f && p.estado === 'PENDIENTE'));
  const jugadas = new Set(partidos.filter((p) => p.estado === 'JUGADO').map((p) => p.fase));
  const actual = pendiente ?? (estado === 'FINALIZADO' ? null : fases.find((f) => !jugadas.has(f)) ?? null);
  const iActual = actual ? fases.indexOf(actual) : fases.length;
  return fases.map((fase, i) => ({
    fase,
    nombre: NOMBRE_CORTO[fase],
    estado: i < iActual ? 'hecha' : i === iActual ? 'actual' : 'pendiente'
  }));
}

/** Próximo partido programado desde ahora; si ninguno tiene horario, el primer pendiente "sin horario aún". */
function proximoPartido(partidos: Partido[], ahora: Date): TarjetaTorneo['proximo'] {
  const pendientes = partidos.filter((p) => p.estado === 'PENDIENTE');
  if (pendientes.length === 0) return null;
  const ahoraTexto = aTexto(ahora);
  const programados = pendientes
    .filter((p) => p.fecha && p.horaInicio && `${p.fecha}T${p.horaInicio.slice(0, 5)}` >= ahoraTexto)
    .sort((a, b) => `${a.fecha}${a.horaInicio}`.localeCompare(`${b.fecha}${b.horaInicio}`));
  const p = programados[0] ?? pendientes[0];
  const partido = `${p.local} vs ${p.visitante}`;
  if (!programados[0] || !p.fecha || !p.horaInicio) return { partido, donde: null };
  const [a, m, d] = p.fecha.split('-').map(Number);
  const dia = DIAS[new Date(a, m - 1, d).getDay()];
  return { partido, donde: `${p.cancha} · ${dia} ${d} ${MESES[m - 1]} · ${p.horaInicio.slice(0, 5)}` };
}

/** Fecha y hora local como "2026-12-06T18:00", comparable con la de los partidos. */
function aTexto(f: Date): string {
  const dos = (n: number) => String(n).padStart(2, '0');
  return `${f.getFullYear()}-${dos(f.getMonth() + 1)}-${dos(f.getDate())}T${dos(f.getHours())}:${dos(f.getMinutes())}`;
}

/** Arma la tarjeta de un campeonato con sus equipos, partidos, posiciones y goleadores. */
export function armarTarjeta(d: DatosTorneo, ahora: Date = new Date()): TarjetaTorneo {
  const c = d.campeonato;
  const jugados = d.partidos.filter((p) => p.estado === 'JUGADO');
  const goles = jugados.reduce((suma, p) => suma + (p.golesLocal ?? 0) + (p.golesVisitante ?? 0), 0);
  const final = d.partidos.find((p) => p.fase === 'FINAL' && p.estado === 'JUGADO');
  const subcampeon = final && final.idGanador !== null
    ? (final.idGanador === final.idLocal ? final.visitante : final.local)
    : null;
  const lideres = d.posiciones.map((g) => g.filas[0]).filter((f) => !!f);
  const lider = lideres.sort((a, b) => b.pts - a.pts || b.dg - a.dg)[0];
  const goleador = d.goleadores[0];
  const formato = d.equipos.length >= 12 || c.estado === 'INSCRIPCIONES'
    ? 'Grupos + eliminatoria' : 'Grupos + semifinales';

  return {
    id: c.id,
    nombre: c.nombre,
    estado: c.estado,
    premio: c.premio,
    fechas: textoFechas(c.fechaInicio, c.fechaFin),
    formato,
    equipos: d.equipos.length,
    cupoMaximo: MAX_EQUIPOS,
    escudos: d.equipos.slice(0, 6).map((e) => iniciales(e.nombre)),
    faltan: cuentaRegresiva(c.fechaInicio, ahora),
    fases: lineaDeFases(d.equipos.length, d.partidos, c.estado),
    partidosJugados: jugados.length,
    partidosTotales: d.partidos.length,
    goles,
    proximo: c.estado === 'EN_CURSO' ? proximoPartido(d.partidos, ahora) : null,
    lider: lider ? { equipo: lider.equipo, pts: lider.pts } : null,
    goleador: goleador ? { jugador: goleador.jugador, goles: goleador.goles } : null,
    campeon: c.campeon,
    subcampeon
  };
}

/** Cifras de la franja de arriba de la página. */
export interface ResumenTorneos {
  activos: number;
  equiposEnJuego: number;
  partidosJugados: number;
  goles: number;
}

export function resumirTorneos(tarjetas: TarjetaTorneo[]): ResumenTorneos {
  const activas = tarjetas.filter((t) => t.estado === 'INSCRIPCIONES' || t.estado === 'EN_CURSO');
  return {
    activos: activas.length,
    equiposEnJuego: activas.reduce((s, t) => s + t.equipos, 0),
    partidosJugados: tarjetas.reduce((s, t) => s + t.partidosJugados, 0),
    goles: tarjetas.reduce((s, t) => s + t.goles, 0)
  };
}
