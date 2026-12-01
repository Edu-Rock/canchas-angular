import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { forkJoin } from 'rxjs';
import { CampeonatoService } from '../../services/campeonato.service';
import { AuthService } from '../../services/auth.service';
import { Campeonato, Equipo, Goleador, Partido, PosicionesGrupo } from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';
import { TablaPosiciones } from '../torneo/tabla-posiciones/tabla-posiciones';
import { ListaPartidos } from '../torneo/lista-partidos/lista-partidos';
import { Llaves } from '../torneo/llaves/llaves';
import { TablaGoleadores } from '../torneo/tabla-goleadores/tabla-goleadores';
import { InscripcionCampeonato } from '../inscripcion-campeonato/inscripcion-campeonato';

type Pestana = 'posiciones' | 'partidos' | 'llaves' | 'goleadores' | 'equipos';

/** Vista pública de un campeonato con pestañas. */
@Component({
  selector: 'app-campeonato-detalle',
  standalone: true,
  imports: [RouterLink, TablaPosiciones, ListaPartidos, Llaves, TablaGoleadores, InscripcionCampeonato],
  templateUrl: './campeonato-detalle.html',
  styleUrl: './campeonato-detalle.css'
})
export class CampeonatoDetalle implements OnInit {
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly route = inject(ActivatedRoute);
  protected readonly auth = inject(AuthService);

  readonly campeonato = signal<Campeonato | null>(null);
  readonly equipos = signal<Equipo[]>([]);
  readonly partidos = signal<Partido[]>([]);
  readonly posiciones = signal<PosicionesGrupo[]>([]);
  readonly goleadores = signal<Goleador[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly pestana = signal<Pestana>('posiciones');

  readonly pestanas: { id: Pestana; titulo: string }[] = [
    { id: 'posiciones', titulo: 'Posiciones' },
    { id: 'partidos', titulo: 'Partidos' },
    { id: 'llaves', titulo: 'Llaves' },
    { id: 'goleadores', titulo: 'Goleadores' },
    { id: 'equipos', titulo: 'Equipos' }
  ];

  readonly jugados = computed(() => this.partidos().filter((p) => p.estado === 'JUGADO').length);

  /** Un equipo se inscribió en línea (modo directo): se actualiza la lista de equipos. */
  recargarEquipos(): void {
    const c = this.campeonato();
    if (!c) return;
    this.campeonatoService.equipos(c.id).subscribe({ next: (lista) => this.equipos.set(lista) });
  }

  ngOnInit(): void {
    const id = Number(this.route.snapshot.paramMap.get('id'));
    forkJoin({
      campeonato: this.campeonatoService.obtener(id),
      equipos: this.campeonatoService.equipos(id),
      partidos: this.campeonatoService.partidos(id),
      posiciones: this.campeonatoService.posiciones(id),
      goleadores: this.campeonatoService.goleadores(id)
    }).subscribe({
      next: (datos) => {
        this.campeonato.set(datos.campeonato);
        this.equipos.set(datos.equipos);
        this.partidos.set(datos.partidos);
        this.posiciones.set(datos.posiciones);
        this.goleadores.set(datos.goleadores);
        if (datos.partidos.length === 0) {
          this.pestana.set('equipos');
        } else if (datos.partidos.some((p) => p.fase !== 'GRUPOS')) {
          this.pestana.set('llaves');
        }
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar el campeonato.'));
        this.loading.set(false);
      }
    });
  }
}