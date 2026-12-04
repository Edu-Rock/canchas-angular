import { Component, DestroyRef, OnInit, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { HttpErrorResponse } from '@angular/common/http';
import { Observable, catchError, forkJoin, map, of } from 'rxjs';
import { CampeonatoService } from '../../services/campeonato.service';
import { Campeonato } from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';
import { DatosTorneo, ORDEN_ESTADO, TarjetaTorneo, armarTarjeta, resumirTorneos } from '../../models/tarjeta-torneo';
import { TarjetaCampeonato } from '../tarjeta-campeonato/tarjeta-campeonato';

/** Lista pública de campeonatos: franja de resumen y una tarjeta grande con gráficos por torneo. */
@Component({
  selector: 'app-campeonatos-list',
  standalone: true,
  imports: [TarjetaCampeonato],
  templateUrl: './campeonatos-list.html',
  styleUrl: './campeonatos-list.css'
})
export class CampeonatosList implements OnInit {
  private readonly campeonatoService = inject(CampeonatoService);

  private readonly destroyRef = inject(DestroyRef);

  readonly tarjetas = signal<TarjetaTorneo[]>([]);
  /** Torneos cuya tarjeta aún espera equipos, partidos y tablas (se ven con un esqueleto). */
  readonly pendientes = signal<ReadonlySet<number>>(new Set());
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly resumen = computed(() => resumirTorneos(this.tarjetas()));
  readonly resumenListo = computed(() => this.pendientes().size === 0);

  /**
   * Las tarjetas salen apenas llega la lista (nombre, estado, fechas, premio) y cada una se completa
   * por su cuenta cuando llegan sus datos: un torneo con muchos partidos no hace esperar a los demás.
   */
  ngOnInit(): void {
    this.campeonatoService.listar().pipe(takeUntilDestroyed(this.destroyRef)).subscribe({
      next: (pagina) => {
        const lista = [...pagina.contenido].sort((a, b) => ORDEN_ESTADO[a.estado] - ORDEN_ESTADO[b.estado]);
        this.tarjetas.set(lista.map((c) => armarTarjeta({ campeonato: c, equipos: [], partidos: [], posiciones: [], goleadores: [] })));
        this.pendientes.set(new Set(lista.map((c) => c.id)));
        this.loading.set(false);
        lista.forEach((c) => this.completar(c));
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar los campeonatos.'));
        this.loading.set(false);
      }
    });
  }

  private completar(c: Campeonato): void {
    this.cargarDatos(c).pipe(takeUntilDestroyed(this.destroyRef)).subscribe((datos) => {
      const tarjeta = armarTarjeta(datos);
      this.tarjetas.update((ts) => ts.map((t) => (t.id === c.id ? tarjeta : t)));
      this.pendientes.update((ids) => new Set([...ids].filter((id) => id !== c.id)));
    });
  }

  /** Equipos y partidos de cada torneo; posiciones y goleadores solo si ya se juega. Si algo falla, la tarjeta sale igual con lo que haya. */
  private cargarDatos(c: Campeonato): Observable<DatosTorneo> {
    const jugando = c.estado === 'EN_CURSO' || c.estado === 'FINALIZADO';
    return forkJoin({
      equipos: this.campeonatoService.equipos(c.id).pipe(catchError(() => of([]))),
      partidos: this.campeonatoService.partidos(c.id).pipe(catchError(() => of([]))),
      posiciones: c.estado === 'EN_CURSO'
        ? this.campeonatoService.posiciones(c.id).pipe(catchError(() => of([])))
        : of([]),
      goleadores: jugando
        ? this.campeonatoService.goleadores(c.id).pipe(catchError(() => of([])))
        : of([])
    }).pipe(map((d) => ({ campeonato: c, ...d })));
  }
}
