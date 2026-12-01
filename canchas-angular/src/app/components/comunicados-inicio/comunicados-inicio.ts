import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { ComunicadoService } from '../../services/comunicado.service';
import { Comunicado, iconoComunicado } from '../../models/comunicado';

/**
 * Comunicados vigentes en la página de inicio (GET /api/comunicados, público).
 * Muestra 3 y permite desplegar el resto. Si no hay comunicados o el backend no responde, no se muestra nada.
 */
@Component({
  selector: 'app-comunicados-inicio',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './comunicados-inicio.html',
  styleUrl: './comunicados-inicio.css'
})
export class ComunicadosInicio implements OnInit {
  private readonly servicio = inject(ComunicadoService);

  readonly comunicados = signal<Comunicado[]>([]);
  readonly verTodos = signal(false);
  readonly visibles = computed(() => (this.verTodos() ? this.comunicados() : this.comunicados().slice(0, 3)));

  protected readonly icono = iconoComunicado;

  ngOnInit(): void {
    this.servicio.vigentes().subscribe({
      next: (lista) => this.comunicados.set(lista),
      error: () => this.comunicados.set([])
    });
  }

  /** "2026-12-01T10:30:00" → "1 dic." */
  fecha(valor: string): string {
    const d = new Date(valor);
    return Number.isNaN(d.getTime()) ? '' : d.toLocaleDateString('es-PE', { day: 'numeric', month: 'short' });
  }

  /** Separa la ruta y los parámetros de un enlace interno ("/reservar?cancha=2"). */
  ruta(enlace: string): string {
    return enlace.split('?')[0];
  }

  parametros(enlace: string): Record<string, string> {
    const consulta = enlace.split('?')[1];
    return consulta ? Object.fromEntries(new URLSearchParams(consulta)) : {};
  }
}