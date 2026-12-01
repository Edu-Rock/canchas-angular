import { Component, computed, input, signal } from '@angular/core';

/** Colores del césped según la superficie: [franja base, franja clara]. */
const PALETAS = {
  natural: ['#3d7f2f', '#468c37'],
  sintetico: ['#1f9d4c', '#26ab55']
} as const;

/**
 * Imagen de una cancha.
 * - Si la cancha tiene foto (imagenUrl), muestra la foto.
 * - Si no (o si la foto no carga), dibuja una ilustración en SVG según lo que describe la cancha:
 *   grass natural más oscuro, sintético más brillante y techo con luces si es techada.
 */
@Component({
  selector: 'app-ilustracion-cancha',
  standalone: true,
  templateUrl: './ilustracion-cancha.html',
  styleUrl: './ilustracion-cancha.css'
})
export class IlustracionCancha {
  readonly tipoGrass = input('');
  readonly nombre = input('');
  readonly imagenUrl = input<string | null | undefined>(null);
  readonly etiqueta = input('');

  /** Se activa si la foto no carga: se vuelve a la ilustración. */
  readonly fotoRota = signal(false);

  readonly mostrarFoto = computed(() => !!this.imagenUrl() && !this.fotoRota());
  readonly natural = computed(() => this.tipoGrass().toLowerCase().includes('natural'));
  readonly techada = computed(() => `${this.tipoGrass()} ${this.nombre()}`.toLowerCase().includes('techad'));
  readonly base = computed(() => (this.natural() ? PALETAS.natural[0] : PALETAS.sintetico[0]));
  readonly franja = computed(() => (this.natural() ? PALETAS.natural[1] : PALETAS.sintetico[1]));
}