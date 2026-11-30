import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CampeonatoService } from '../../services/campeonato.service';
import { Campeonato } from '../../models/campeonato';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Administración de campeonatos: listar, crear, editar, gestionar y eliminar. */
@Component({
  selector: 'app-admin-campeonatos',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin-campeonatos.html',
  styleUrl: './admin-campeonatos.css'
})
export class AdminCampeonatos implements OnInit {
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly toast = inject(ToastService);

  readonly campeonatos = signal<Campeonato[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');
  readonly confirmandoId = signal<number | null>(null);
  readonly eliminandoId = signal<number | null>(null);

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

  pedirConfirmacion(id: number): void {
    this.confirmandoId.set(id);
  }

  eliminar(c: Campeonato): void {
    this.eliminandoId.set(c.id);
    this.campeonatoService.eliminar(c.id).subscribe({
      next: () => {
        this.campeonatos.update((lista) => lista.filter((x) => x.id !== c.id));
        this.toast.exito('Campeonato eliminado', c.nombre);
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        this.toast.error('No se pudo eliminar el campeonato', mensajeDeError(err, 'Intenta nuevamente.'));
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      }
    });
  }
}