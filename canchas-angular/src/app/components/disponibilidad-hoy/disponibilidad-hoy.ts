import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { DisponibilidadDia, nombreModalidad } from '../../models/cancha';
import { mensajeDeError } from '../../models/api-error';
import { hhmm } from '../../models/reserva';

interface Dia {
  fecha: string;
  etiqueta: string;
  titulo: string;
}

type Nivel = 'alto' | 'medio' | 'bajo' | 'cerrada';

/** Fecha local "yyyy-MM-dd" (sin desfase de zona horaria). */
function iso(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

/**
 * Tarjetas de disponibilidad del día (página de inicio).
 * Una sola petición pública: GET /api/canchas/disponibilidad?fecha=...
 */
@Component({
  selector: 'app-disponibilidad-hoy',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './disponibilidad-hoy.html',
  styleUrl: './disponibilidad-hoy.css'
})
export class DisponibilidadHoy implements OnInit {
  private readonly canchaService = inject(CanchaService);

  /** Hoy y los 6 días siguientes. */
  readonly dias: Dia[] = Array.from({ length: 7 }, (_, i) => {
    const d = new Date();
    d.setDate(d.getDate() + i);
    const corto = new Intl.DateTimeFormat('es-PE', { weekday: 'short', day: 'numeric' }).format(d).replace('.', '');
    const largo = new Intl.DateTimeFormat('es-PE', { weekday: 'long', day: 'numeric', month: 'long' }).format(d);
    const etiqueta = i === 0 ? 'Hoy' : i === 1 ? 'Mañana' : corto.charAt(0).toUpperCase() + corto.slice(1);
    return { fecha: iso(d), etiqueta, titulo: `${etiqueta}, ${largo}` };
  });

  readonly diaSeleccionado = signal<Dia>(this.dias[0]);
  readonly tarjetas = signal<DisponibilidadDia[]>([]);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');

  readonly totalLibres = computed(() => this.tarjetas().reduce((suma, t) => suma + t.horasLibres, 0));

  protected readonly hhmm = hhmm;
  protected readonly nombreModalidad = nombreModalidad;

  ngOnInit(): void {
    this.cargar(this.dias[0]);
  }

  cargar(dia: Dia): void {
    this.diaSeleccionado.set(dia);
    this.cargando.set(true);
    this.errorMessage.set('');
    this.canchaService.disponibilidadDia(dia.fecha).subscribe({
      next: (lista) => {
        this.tarjetas.set(lista);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.tarjetas.set([]);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible consultar la disponibilidad.'));
        this.cargando.set(false);
      }
    });
  }

  /** Color del aviso: verde (más de 3 libres), ámbar (1 a 3), rojo (completo), gris (cerrada). */
  nivel(t: DisponibilidadDia): Nivel {
    if (t.estado !== 'DISPONIBLE') return 'cerrada';
    if (t.horasLibres === 0) return 'bajo';
    return t.horasLibres <= 3 ? 'medio' : 'alto';
  }

  aviso(t: DisponibilidadDia): string {
    if (t.estado === 'MANTENIMIENTO') return 'En mantenimiento';
    if (t.estado !== 'DISPONIBLE') return 'No disponible';
    if (t.horasLibres === 0) return 'Completo';
    if (t.horasLibres === 1) return 'Queda 1 horario';
    return t.horasLibres <= 3 ? `Quedan ${t.horasLibres} horarios` : `${t.horasLibres} horarios libres`;
  }

  porcentajeOcupado(t: DisponibilidadDia): number {
    return t.horasTotales > 0 ? Math.round((t.horasReservadas / t.horasTotales) * 100) : 0;
  }

  /** Precio aproximado por jugador (si se conoce la capacidad). */
  precioPorJugador(t: DisponibilidadDia): string | null {
    if (!t.capacidadJugadores) return null;
    return (t.precioHora / t.capacidadJugadores).toFixed(1).replace('.0', '');
  }

  /** Detalle "Fútbol 7 · Sintético · 60 min" sin partes vacías. */
  detalle(t: DisponibilidadDia): string {
    return [nombreModalidad(t.modalidad), t.tipoGrass, '60 min'].filter((x) => x).join(' · ');
  }
}