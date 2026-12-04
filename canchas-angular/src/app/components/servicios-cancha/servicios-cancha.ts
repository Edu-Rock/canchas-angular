import { Component, computed, input } from '@angular/core';
import { SERVICIOS_CANCHA, ServicioCancha } from '../../models/cancha';

/** Chips con los servicios de una cancha (🚻 Baños, 💡 Iluminación...). No muestra nada si no tiene. */
@Component({
  selector: 'app-servicios-cancha',
  standalone: true,
  template: `
    @if (lista().length) {
      <ul class="servicios" aria-label="Servicios de la cancha">
        @for (s of lista(); track s.valor) {
          <li><span aria-hidden="true">{{ s.icono }}</span> {{ s.etiqueta }}</li>
        }
      </ul>
    }
  `,
  styles: `
    .servicios { display: flex; flex-wrap: wrap; gap: 6px; margin: 10px 0 0; padding: 0; list-style: none; }
    .servicios li { padding: 3px 9px; border-radius: 999px; background: #ecfdf5; color: #065f46;
      font-size: 0.8rem; font-weight: 600; border: 1px solid #a7f3d0; }
  `
})
export class ServiciosCancha {
  readonly servicios = input<ServicioCancha[] | null | undefined>([]);

  /** En el orden de SERVICIOS_CANCHA, con su icono y nombre. */
  readonly lista = computed(() => {
    const elegidos = this.servicios() ?? [];
    return SERVICIOS_CANCHA.filter((s) => elegidos.includes(s.valor));
  });
}
