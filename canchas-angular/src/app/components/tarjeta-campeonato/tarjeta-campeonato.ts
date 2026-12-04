import { Component, computed, input } from '@angular/core';
import { RouterLink } from '@angular/router';
import { TarjetaTorneo } from '../../models/tarjeta-torneo';

/** Largo de la circunferencia del anillo de cupos (radio 30): 2·π·30. */
const CIRCUNFERENCIA = 188.5;

/**
 * Tarjeta grande de un campeonato con portada ilustrada y gráficos según su estado:
 * - Inscripciones: anillo de cupos, escudos de inscritos y cuenta regresiva.
 * - En juego: línea de fases, próximo partido, líder y goleador.
 * - Finalizado: podio (campeón y subcampeón), bota de oro y barras de goles y partidos.
 */
@Component({
  selector: 'app-tarjeta-campeonato',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './tarjeta-campeonato.html',
  styleUrl: './tarjeta-campeonato.css'
})
export class TarjetaCampeonato {
  readonly t = input.required<TarjetaTorneo>();
  /** true mientras llegan equipos y partidos: en lugar de los gráficos se ve un esqueleto. */
  readonly cargando = input(false);

  readonly etiquetaEstado = computed(() => {
    const textos = { INSCRIPCIONES: 'Inscripciones abiertas', EN_CURSO: 'En juego', FINALIZADO: 'Finalizado', CANCELADO: 'Cancelado' };
    return textos[this.t().estado];
  });

  /** Trazo del anillo: la parte verde es la proporción de cupos ocupados. */
  readonly trazoCupos = computed(() => {
    const parte = Math.min(1, this.t().equipos / this.t().cupoMaximo) * CIRCUNFERENCIA;
    return `${parte.toFixed(1)} ${CIRCUNFERENCIA}`;
  });

  readonly cuposLibres = computed(() => Math.max(0, this.t().cupoMaximo - this.t().equipos));

  /** Ancho de la barra de partidos jugados, en %. */
  readonly avancePartidos = computed(() => {
    const t = this.t();
    return t.partidosTotales === 0 ? 0 : Math.round((t.partidosJugados / t.partidosTotales) * 100);
  });

  /** Barra de goles: promedio por partido sobre 5 (un partido de 5 goles o más llena la barra). */
  readonly barraGoles = computed(() => {
    const t = this.t();
    return t.partidosJugados === 0 ? 0 : Math.min(100, Math.round((t.goles / t.partidosJugados / 5) * 100));
  });

  readonly textoBoton = computed(() => {
    const textos = {
      INSCRIPCIONES: 'Inscribe a tu equipo →',
      EN_CURSO: 'Ver tabla y partidos →',
      FINALIZADO: 'Ver campeón y tabla final →',
      CANCELADO: 'Ver detalle →'
    };
    return textos[this.t().estado];
  });

  /** Posición x de cada paso de la línea de fases (de 14 a 206 en un ancho de 220). */
  xFase(i: number): number {
    const total = this.t().fases.length;
    return total <= 1 ? 110 : 14 + (192 / (total - 1)) * i;
  }
}
