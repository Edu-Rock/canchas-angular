import { Component, computed, input } from '@angular/core';
import { FASES_ELIMINATORIAS, Fase, NOMBRE_FASE, Partido } from '../../../models/campeonato';

interface Columna {
  fase: Fase;
  titulo: string;
  /** Partido real o null si esa llave aún no se define. */
  llaves: (Partido | null)[];
}

/** Cuadro eliminatorio: cuartos → semifinal → final, con casillas "Por definir". */
@Component({
  selector: 'app-llaves',
  standalone: true,
  templateUrl: './llaves.html',
  styleUrl: './llaves.css'
})
export class Llaves {
  readonly partidos = input.required<Partido[]>();
  /** Cantidad de grupos (2 → empieza en semifinal, 4 → en cuartos). */
  readonly grupos = input<number>(0);
  readonly campeon = input<string | null>(null);

  readonly columnas = computed<Columna[]>(() => {
    const eliminatorios = this.partidos().filter((p) => p.fase !== 'GRUPOS');
    const primeraFase: Fase | null = this.grupos() === 4 || eliminatorios.some((p) => p.fase === 'CUARTOS')
      ? 'CUARTOS'
      : this.grupos() === 2 || eliminatorios.length > 0 ? 'SEMIFINAL' : null;
    if (!primeraFase) {
      return [];
    }
    const fases = FASES_ELIMINATORIAS.slice(FASES_ELIMINATORIAS.indexOf(primeraFase));
    let cantidad = primeraFase === 'CUARTOS' ? 4 : 2;
    return fases.map((fase) => {
      const deFase = eliminatorios.filter((p) => p.fase === fase);
      const llaves = Array.from({ length: cantidad }, (_, i) => deFase.find((p) => p.llave === i + 1) ?? null);
      cantidad = Math.max(1, cantidad / 2);
      return { fase, titulo: NOMBRE_FASE[fase], llaves };
    });
  });
}
