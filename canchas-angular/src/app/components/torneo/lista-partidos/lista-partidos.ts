import { Component, computed, input, output } from '@angular/core';
import { NOMBRE_FASE, Partido, textoProgramacion } from '../../../models/campeonato';

interface Bloque {
  titulo: string;
  partidos: Partido[];
}

/**
 * Partidos agrupados por "Grupo A · Fecha 1", "Semifinal", etc.
 * Si se pasa "editables", muestra el botón para registrar o corregir el resultado.
 */
@Component({
  selector: 'app-lista-partidos',
  standalone: true,
  templateUrl: './lista-partidos.html',
  styleUrl: './lista-partidos.css'
})
export class ListaPartidos {
  readonly partidos = input.required<Partido[]>();
  /** ids de partidos que el administrador puede editar ahora. */
  readonly editables = input<ReadonlySet<number>>(new Set());
  readonly editar = output<Partido>();
  /** ids de partidos a los que el administrador puede asignar cancha y horario (mejora 4). */
  readonly programables = input<ReadonlySet<number>>(new Set());
  readonly programar = output<Partido>();

  protected readonly textoProgramacion = textoProgramacion;

  readonly bloques = computed<Bloque[]>(() => {
    const mapa = new Map<string, Partido[]>();
    for (const p of this.partidos()) {
      const titulo = p.fase === 'GRUPOS'
        ? `Grupo ${p.grupo} · Fecha ${p.jornada}`
        : NOMBRE_FASE[p.fase];
      const lista = mapa.get(titulo) ?? [];
      lista.push(p);
      mapa.set(titulo, lista);
    }
    return [...mapa.entries()].map(([titulo, partidos]) => ({ titulo, partidos }));
  });

  goleadoresDe(p: Partido, idEquipo: number): string {
    return p.goles
      .filter((g) => g.idEquipo === idEquipo)
      .map((g) => (g.cantidad > 1 ? `${g.jugador} (${g.cantidad})` : g.jugador))
      .join(', ');
  }
}
