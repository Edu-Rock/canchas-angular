import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { Observable, catchError, forkJoin, map, of, switchMap } from 'rxjs';
import { CanchaService } from '../../services/cancha.service';
import { ReservaService } from '../../services/reserva.service';
import { Cancha, FILTRO_VACIO, FiltroCanchas, filtrarCanchas, nombreModalidad, textoPrecio } from '../../models/cancha';
import { Disponibilidad, bloqueDeTorneo, hhmm, hoyISO } from '../../models/reserva';
import { IlustracionCancha } from '../ilustracion-cancha/ilustracion-cancha';
import { FiltrosCanchas } from '../filtros-canchas/filtros-canchas';
import { ServiciosCancha } from '../servicios-cancha/servicios-cancha';

/** Un bloque de 1 hora de la línea de horarios de hoy. */
export interface BloqueHoy {
  hora: string;
  estado: 'libre' | 'reservado' | 'pasado' | 'torneo';
}

/** Lo que muestra cada ficha: la cancha + sus horarios de hoy (si está disponible). */
export interface FichaCancha {
  cancha: Cancha;
  modalidad: string;
  capacidad: string;
  bloques: BloqueHoy[];
  libres: number;
  /** "HH:00" del próximo bloque libre de hoy, o null. */
  proximo: string | null;
  apertura: string;
  cierre: string;
  /** Día que muestra la línea: hoy o, si hoy ya no queda nada libre, mañana. */
  fecha: string;
  dia: 'hoy' | 'mañana';
}

/**
 * Listado público de canchas (propuesta B): ficha por cancha con ilustración o foto,
 * modalidad, capacidad, precio y la línea de horarios de HOY (libre / reservado / ya pasó).
 * Usa endpoints públicos: GET /api/canchas y GET /api/reservas/disponibilidad por cada cancha disponible.
 */
@Component({
  selector: 'app-canchas-list',
  standalone: true,
  imports: [RouterLink, IlustracionCancha, FiltrosCanchas, ServiciosCancha],
  templateUrl: './canchas-list.html',
  styleUrl: './canchas-list.css'
})
export class CanchasList implements OnInit {
  private readonly canchaService = inject(CanchaService);
  private readonly reservaService = inject(ReservaService);

  readonly fichas = signal<FichaCancha[]>([]);
  /** Filtros de formato, superficie, precio y servicios (mejora 3). */
  readonly filtro = signal<FiltroCanchas>(FILTRO_VACIO);
  readonly canchas = computed(() => this.fichas().map((f) => f.cancha));
  readonly fichasFiltradas = computed(() => {
    const visibles = new Set(filtrarCanchas(this.canchas(), this.filtro()).map((c) => c.id));
    return this.fichas().filter((f) => visibles.has(f.cancha.id));
  });
  protected readonly textoPrecio = textoPrecio;
  protected readonly filtroVacio = FILTRO_VACIO;
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly hoy = hoyISO();
  readonly manana = this.sumarDia(this.hoy);
  readonly fechaTexto = new Date().toLocaleDateString('es-PE', { weekday: 'long', day: 'numeric', month: 'long' });

  ngOnInit(): void {
    this.canchaService.getCanchas().pipe(
      switchMap((canchas) => {
        if (canchas.length === 0) return of([] as FichaCancha[]);
        return forkJoin(canchas.map((c) => this.ficha(c)));
      })
    ).subscribe({
      next: (fichas) => {
        this.fichas.set(fichas);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        console.error('Error HTTP:', err);
        if (err.status === 0) {
          this.errorMessage.set('No hay conexión con el servidor. Verifique que demospring esté corriendo en el puerto 8080.');
        } else if (err.status === 401 || err.status === 403) {
          this.errorMessage.set('No tiene permiso para ver las canchas.');
        } else {
          this.errorMessage.set('No fue posible cargar las canchas. Intente nuevamente.');
        }
        this.loading.set(false);
      }
    });
  }

  /** Para las canchas DISPONIBLES pide los horarios de hoy; si esa consulta falla, la ficha sale sin línea de horarios. */
  private ficha(cancha: Cancha): Observable<FichaCancha> {
    const base: FichaCancha = {
      cancha,
      modalidad: nombreModalidad(cancha.modalidad) || 'Por definir',
      capacidad: cancha.capacidadJugadores ? `${cancha.capacidadJugadores} jugadores` : '—',
      bloques: [],
      libres: 0,
      proximo: null,
      apertura: '08:00',
      cierre: '23:00',
      fecha: this.hoy,
      dia: 'hoy'
    };
    if (cancha.estado !== 'DISPONIBLE') return of(base);
    return this.reservaService.disponibilidad(cancha.id, this.hoy).pipe(
      switchMap((d) => {
        const deHoy: FichaCancha = { ...base, ...this.horarios(d) };
        if (deHoy.libres > 0) return of(deHoy);
        // Hoy ya no queda nada libre (por ejemplo, de noche): se muestran los horarios de mañana
        return this.reservaService.disponibilidad(cancha.id, this.manana).pipe(
          map((m): FichaCancha => ({ ...base, ...this.horarios(m), fecha: this.manana, dia: 'mañana' })),
          catchError(() => of(deHoy))
        );
      }),
      catchError(() => of(base))
    );
  }

  /** Arma los bloques de 1 hora entre apertura y cierre. Un bloque que ya empezó cuenta como "pasado". */
  horarios(d: Disponibilidad, ahora: Date = new Date()): Pick<FichaCancha, 'bloques' | 'libres' | 'proximo' | 'apertura' | 'cierre'> {
    const libres = new Set(d.libres.map((b) => hhmm(b.horaInicio)));
    const apertura = Number(hhmm(d.horaApertura).slice(0, 2));
    const cierre = Number(hhmm(d.horaCierre).slice(0, 2));
    const esHoy = d.fecha === this.hoy;
    const bloques: BloqueHoy[] = [];
    for (let h = apertura; h < cierre; h++) {
      const hora = `${String(h).padStart(2, '0')}:00`;
      const pasado = esHoy && h <= ahora.getHours();
      const ocupado = bloqueDeTorneo(d, hora) ? 'torneo' : 'reservado';
      bloques.push({ hora, estado: pasado ? 'pasado' : libres.has(hora) ? 'libre' : ocupado });
    }
    const disponibles = bloques.filter((b) => b.estado === 'libre');
    return {
      bloques,
      libres: disponibles.length,
      proximo: disponibles[0]?.hora ?? null,
      apertura: hhmm(d.horaApertura),
      cierre: hhmm(d.horaCierre)
    };
  }

  /** Marcas de la escala bajo la línea de horarios (cada 4 horas + el cierre). */
  marcas(f: FichaCancha): string[] {
    const horas = f.bloques.filter((_, i) => i % 4 === 0).map((b) => b.hora.slice(0, 2));
    return [...horas, f.cierre.slice(0, 2)];
  }

  private sumarDia(iso: string): string {
    const [a, m, d] = iso.split('-').map(Number);
    const f = new Date(a, m - 1, d + 1);
    return `${f.getFullYear()}-${String(f.getMonth() + 1).padStart(2, '0')}-${String(f.getDate()).padStart(2, '0')}`;
  }

  textoBloque(b: BloqueHoy): string {
    const textos = { libre: 'libre', reservado: 'reservado', pasado: 'ya pasó', torneo: 'ocupada por torneo' };
    return `${b.hora} · ${textos[b.estado]}`;
  }
}