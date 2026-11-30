import { Component, input } from '@angular/core';
import { Goleador } from '../../../models/campeonato';

@Component({
  selector: 'app-tabla-goleadores',
  standalone: true,
  templateUrl: './tabla-goleadores.html',
  styleUrl: './tabla-goleadores.css'
})
export class TablaGoleadores {
  readonly goleadores = input.required<Goleador[]>();
}
