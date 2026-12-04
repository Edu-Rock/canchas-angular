import { Component, computed, input, model } from '@angular/core';
import { Cancha, FILTRO_VACIO, FiltroCanchas, MODALIDADES, Modalidad, SERVICIOS_CANCHA, ServicioCancha } from '../../models/cancha';

/**
 * Barra de filtros del listado de canchas (mejora 3): formato, superficie, precio máximo y servicios.
 * Las opciones salen de las canchas que existen (solo se ofrecen formatos y superficies que hay).
 * Uso: <app-filtros-canchas [canchas]="lista" [(filtro)]="filtro" />
 */
@Component({
  selector: 'app-filtros-canchas',
  standalone: true,
  templateUrl: './filtros-canchas.html',
  styleUrl: './filtros-canchas.css'
})
export class FiltrosCanchas {
  readonly canchas = input<Cancha[]>([]);
  readonly filtro = model<FiltroCanchas>(FILTRO_VACIO);

  readonly servicios = SERVICIOS_CANCHA;

  /** Formatos presentes en las canchas, en el orden de MODALIDADES. */
  readonly formatos = computed(() => {
    const presentes = new Set(this.canchas().map((c) => c.modalidad).filter((m) => !!m));
    return MODALIDADES.filter((m) => presentes.has(m.valor));
  });

  /** Superficies (tipo de grass) distintas, sin repetir por mayúsculas. */
  readonly superficies = computed(() => {
    const vistas = new Map<string, string>();
    for (const c of this.canchas()) {
      const clave = c.tipoGrass.trim().toLowerCase();
      if (clave && !vistas.has(clave)) vistas.set(clave, c.tipoGrass.trim());
    }
    return [...vistas.values()].sort((a, b) => a.localeCompare(b, 'es'));
  });

  readonly activo = computed(() => {
    const f = this.filtro();
    return !!f.modalidad || !!f.superficie || f.precioMaximo !== null || f.servicios.length > 0;
  });

  cambiarFormato(evento: Event): void {
    const valor = (evento.target as HTMLSelectElement).value as Modalidad | '';
    this.filtro.update((f) => ({ ...f, modalidad: valor }));
  }

  cambiarSuperficie(evento: Event): void {
    const valor = (evento.target as HTMLSelectElement).value;
    this.filtro.update((f) => ({ ...f, superficie: valor }));
  }

  cambiarPrecio(evento: Event): void {
    const texto = (evento.target as HTMLInputElement).value;
    const valor = texto === '' ? null : Number(texto);
    this.filtro.update((f) => ({ ...f, precioMaximo: valor !== null && valor > 0 ? valor : null }));
  }

  alternarServicio(servicio: ServicioCancha): void {
    this.filtro.update((f) => ({
      ...f,
      servicios: f.servicios.includes(servicio) ? f.servicios.filter((s) => s !== servicio) : [...f.servicios, servicio]
    }));
  }

  limpiar(): void {
    this.filtro.set(FILTRO_VACIO);
  }
}
