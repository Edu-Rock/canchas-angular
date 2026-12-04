import { armarTarjeta, cuentaRegresiva, iniciales, resumirTorneos, textoFechas } from './tarjeta-torneo';
import { Campeonato, Equipo, Partido } from './campeonato';

const campeonato: Campeonato = {
  id: 1, nombre: 'Copa Verano', fechaInicio: '2026-12-08', fechaFin: '2026-12-09', premio: 500,
  estado: 'EN_CURSO', campeon: null
};
const equipo = (id: number, nombre: string): Equipo =>
  ({ id, idCampeonato: 1, nombre, delegado: null, telefono: null, grupo: 'A', jugadores: [] });
const partido = (id: number, extra: Partial<Partido>): Partido => ({
  id, idCampeonato: 1, fase: 'GRUPOS', grupo: 'A', jornada: 1, llave: null, idLocal: 1, local: 'Halcones',
  idVisitante: 2, visitante: 'Real Barrio', golesLocal: null, golesVisitante: null, penalesLocal: null,
  penalesVisitante: null, estado: 'PENDIENTE', idGanador: null, ganador: null, goles: [], ...extra
});

describe('tarjeta-torneo', () => {
  it('escribe fechas legibles e iniciales de escudo', () => {
    expect(textoFechas('2026-12-08', '2026-12-09')).toBe('8 – 9 dic 2026');
    expect(textoFechas('2026-11-28', '2026-12-02')).toBe('28 nov – 2 dic 2026');
    expect(textoFechas('2027-01-01', null)).toBe('1 ene 2027');
    expect(iniciales('Los Galácticos de la Pista')).toBe('LG');
    expect(iniciales('Halcones')).toBe('HA');
  });

  it('cuenta los días y horas que faltan para el inicio', () => {
    expect(cuentaRegresiva('2026-12-08', new Date(2026, 11, 3, 13, 0))).toEqual({ dias: 4, horas: 11 });
    expect(cuentaRegresiva('2026-12-08', new Date(2026, 11, 8, 9, 0))).toBeNull();
  });

  it('en juego: fase actual, próximo partido programado, goles y líder', () => {
    const equipos = Array.from({ length: 8 }, (_, i) => equipo(i + 1, `Equipo ${i + 1}`));
    const partidos = [
      partido(1, { estado: 'JUGADO', golesLocal: 2, golesVisitante: 1, idGanador: 1 }),
      partido(2, { fase: 'SEMIFINAL', grupo: null, fecha: '2026-12-06', horaInicio: '18:00:00', horaFin: '19:00:00', cancha: 'Cancha 1' }),
      partido(3, { fase: 'FINAL', grupo: null })
    ];
    const t = armarTarjeta({
      campeonato, equipos, partidos,
      posiciones: [{ grupo: 'A', filas: [{ posicion: 1, idEquipo: 1, equipo: 'Halcones', pj: 3, pg: 3, pe: 0, pp: 0, gf: 7, gc: 1, dg: 6, pts: 9, clasificado: true }] }],
      goleadores: [{ posicion: 1, idJugador: 5, jugador: 'L. Rojas', equipo: 'Halcones', goles: 7 }]
    }, new Date(2026, 11, 4, 0, 0));

    expect(t.fases.map((f) => `${f.nombre}:${f.estado}`)).toEqual(['Grupos:hecha', 'Semis:actual', 'Final:pendiente']);
    expect(t.proximo).toEqual({ partido: 'Halcones vs Real Barrio', donde: 'Cancha 1 · dom 6 dic · 18:00' });
    expect(t.goles).toBe(3);
    expect(t.lider).toEqual({ equipo: 'Halcones', pts: 9 });
    expect(t.goleador).toEqual({ jugador: 'L. Rojas', goles: 7 });
  });

  it('finalizado: el subcampeón es quien perdió la final', () => {
    const t = armarTarjeta({
      campeonato: { ...campeonato, estado: 'FINALIZADO', campeon: 'Real Barrio' },
      equipos: [], posiciones: [], goleadores: [],
      partidos: [partido(9, { fase: 'FINAL', grupo: null, estado: 'JUGADO', golesLocal: 0, golesVisitante: 1, idGanador: 2 })]
    });
    expect(t.subcampeon).toBe('Halcones');
    expect(t.fases.every((f) => f.estado === 'hecha')).toBe(true);
  });

  it('la franja de resumen suma los torneos activos', () => {
    const base = armarTarjeta({ campeonato, equipos: [equipo(1, 'A'), equipo(2, 'B')], partidos: [], posiciones: [], goleadores: [] });
    const fin = { ...base, estado: 'FINALIZADO' as const, equipos: 8, partidosJugados: 15, goles: 48 };
    expect(resumirTorneos([base, fin])).toEqual({ activos: 1, equiposEnJuego: 2, partidosJugados: 15, goles: 48 });
  });
});
