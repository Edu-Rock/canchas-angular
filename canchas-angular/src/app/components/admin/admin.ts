import { Component, computed, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { AuthService } from '../../services/auth.service';

/** Una opción del panel: a dónde lleva, su ícono y qué hace en una línea. */
interface OpcionPanel {
  ruta: string;
  icono: string;
  titulo: string;
  descripcion: string;
}

/** Un grupo de opciones del panel (Operación del día, Recinto y torneos, Análisis). */
interface GrupoPanel {
  titulo: string;
  /** Tono de los íconos del grupo: verde, dorado o gris. */
  tono: 'verde' | 'dorado' | 'gris';
  opciones: OpcionPanel[];
}

/** Panel de administración (protegido por adminGuard): tarjetas agrupadas por tema. */
@Component({
  selector: 'app-admin',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin.html',
  styleUrl: './admin.css'
})
export class Admin {
  private readonly auth = inject(AuthService);

  /** "Eduardo" de "Eduardo Rodríguez"; vacío si la sesión no trae nombre. */
  readonly nombre = computed(() => {
    const completo = this.auth.usuario()?.nombre ?? '';
    return completo === 'Administrador' ? '' : completo.split(' ')[0];
  });

  readonly grupos: GrupoPanel[] = [
    {
      titulo: 'Operación del día',
      tono: 'verde',
      opciones: [
        { ruta: '/admin/reservas', icono: '📅', titulo: 'Reservas', descripcion: 'Ver, cobrar en efectivo y cancelar' },
        { ruta: '/admin/check-in', icono: '✅', titulo: 'Check-in', descripcion: 'Registrar la llegada con el código del recibo' },
        { ruta: '/reservar', icono: '➕', titulo: 'Nueva reserva', descripcion: 'Para un cliente en el local o por teléfono' }
      ]
    },
    {
      titulo: 'Recinto y torneos',
      tono: 'dorado',
      opciones: [
        { ruta: '/admin/canchas', icono: '🏟️', titulo: 'Canchas', descripcion: 'Precios, hora punta, servicios y estado' },
        { ruta: '/admin/campeonatos', icono: '🏆', titulo: 'Campeonatos', descripcion: 'Equipos, fixture, resultados y horarios' },
        { ruta: '/admin/comunicados', icono: '📣', titulo: 'Comunicados', descripcion: 'Avisos que se ven en la portada' }
      ]
    },
    {
      titulo: 'Análisis',
      tono: 'gris',
      opciones: [
        { ruta: '/admin/reportes', icono: '📊', titulo: 'Reportes', descripcion: 'Ingresos, ocupación, horas pico y clientes' },
        { ruta: '/admin/check-in', icono: '🚫', titulo: 'Inasistencias', descripcion: 'Quién reservó y no vino, con su teléfono' }
      ]
    }
  ];
}
