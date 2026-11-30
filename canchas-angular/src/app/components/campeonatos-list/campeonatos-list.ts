import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CampeonatoService } from '../../services/campeonato.service';
import { Campeonato } from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';

/** Lista pública de campeonatos. */
@Component({
  selector: 'app-campeonatos-list',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './campeonatos-list.html',
  styleUrl: './campeonatos-list.css'
})
export class CampeonatosList implements OnInit {
  private readonly campeonatoService = inject(CampeonatoService);

  readonly campeonatos = signal<Campeonato[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');

  ngOnInit(): void {
    this.campeonatoService.listar().subscribe({
      next: (pagina) => {
        this.campeonatos.set(pagina.contenido);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar los campeonatos.'));
        this.loading.set(false);
      }
    });
  }
}