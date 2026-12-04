import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { RECINTO, enlaceMapa, enlaceTelefono, enlaceWhatsapp, whatsappConfigurado } from '../../recinto.config';

/** Una burbuja del borde "gelatinoso" del pie de página. */
interface Burbuja {
  /** Diámetro en rem. */
  tamanio: number;
  /** Cuánto sube antes de desaparecer, en rem. */
  distancia: number;
  /** Posición horizontal, en %. */
  posicion: number;
  /** Duración de la animación, en segundos. */
  tiempo: number;
  /** Retraso (negativo: la animación ya va empezada al cargar), en segundos. */
  retraso: number;
}

/** Cuántas burbujas: el autor del efecto recomienda 24 o menos para no cargar el navegador. */
const CANTIDAD = 24;

/**
 * Burbujas con valores "al azar" pero siempre los mismos (generador con semilla fija),
 * así el pie se ve igual en cada carga y en las pruebas.
 */
function crearBurbujas(): Burbuja[] {
  let semilla = 20261203;
  const azar = () => {
    semilla = (semilla * 1103515245 + 12345) % 2147483648;
    return semilla / 2147483648;
  };
  return Array.from({ length: CANTIDAD }, (_, i) => ({
    tamanio: 2 + azar() * 4,
    distancia: 6 + azar() * 4,
    // Repartidas a lo ancho (-5 % a 105 %) para que el borde ondule parejo
    posicion: -5 + (i + azar()) * (110 / CANTIDAD),
    tiempo: 2 + azar() * 2,
    retraso: -(2 + azar() * 2)
  }));
}

/**
 * Pie de página con borde de burbujas animadas, en el verde de la app.
 * Efecto adaptado de "CSS Goey footer" de Zed Dash (https://codepen.io/z-/pen/zYxdRQy), licencia MIT.
 */
@Component({
  selector: 'app-pie-pagina',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './pie-pagina.html',
  styleUrl: './pie-pagina.css'
})
export class PiePagina {
  readonly burbujas = crearBurbujas();
  readonly recinto = RECINTO;
  readonly anio = new Date().getFullYear();
  readonly mapa = enlaceMapa();
  readonly telefono = enlaceTelefono();
  readonly whatsapp = whatsappConfigurado() ? enlaceWhatsapp() : null;
}
