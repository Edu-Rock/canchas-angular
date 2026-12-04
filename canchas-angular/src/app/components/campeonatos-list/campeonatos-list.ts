import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { Observable, catchError, forkJoin, map, of, switchMap } from 'rxjs';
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

  readonly tarjetas = signal<TarjetaTorneo[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly resumen = computed(() => resumirTorneos(this.tarjetas()));

  ngOnInit(): void {
    this.campeonatoService.listar().pipe(
      switchMap((pagina) => pagina.contenido.length === 0
        ? of([])
        : forkJoin(pagina.contenido.map((c) => this.cargarDatos(c))))
    ).subscribe({
      next: (datos) => {
        const tarjetas = datos.map((d) => armarTarjeta(d));
        tarjetas.sort((a, b) => ORDEN_ESTADO[a.estado] - ORDEN_ESTADO[b.estado]);
        this.tarjetas.set(tarjetas);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar los campeonatos.'));
        this.loading.set(false);
      }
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
