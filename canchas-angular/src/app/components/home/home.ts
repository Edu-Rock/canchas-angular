import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { DisponibilidadHoy } from '../disponibilidad-hoy/disponibilidad-hoy';
import { RECINTO } from '../../recinto.config';

@Component({
  selector: 'app-home',
  standalone: true,
  imports: [RouterLink, DisponibilidadHoy],
  templateUrl: './home.html',
  styleUrl: './home.css'
})
export class Home {
  protected readonly recinto = RECINTO;
}