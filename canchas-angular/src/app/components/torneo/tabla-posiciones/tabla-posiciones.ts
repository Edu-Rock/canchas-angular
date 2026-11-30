import { Component, input } from '@angular/core';
import { PosicionesGrupo } from '../../../models/campeonato';

/** Tablas de posiciones por grupo. Los clasificados (2 primeros) se marcan en verde. */
@Component({
  selector: 'app-tabla-posiciones',
  standalone: true,
  templateUrl: './tabla-posiciones.html',
  styleUrl: './tabla-posiciones.css'
})
export class TablaPosiciones {
  readonly grupos = input.required<PosicionesGrupo[]>();
}
